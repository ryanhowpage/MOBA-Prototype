"""Generate each champion's own sounds into audio/sfx/champions/<id>_<slot>.wav.

Run from anywhere:  python3 tools/sfx_gen/champions.py <repo root> [id ...]
Slots: q, w, e, r (the ability casts), attack, death (bespoke Voyagers such as
Bivouac and Zerus list their own slots in BESPOKE).

Every champion has a profile: a pitch, a base timbre (sine, saw, square,
triangle or FM), a noise color, optional digital grit, and a motif: a
short layer that sounds like who they are (Ballast's cargo chains, Rime's
ice, Kite's drone rotors, Lumen's medical beeps...). Each ability is the
recipe for its kind (skillshot, dash, shield...) voiced through that
profile, with the motif on top, so every champion's kit sounds like a set
and no two champions sound alike. Ability kinds are read from
data/<id>.tres, so a kit change only needs a re-run. Every cast also gets a
layer voiced from its VFX recipe in visuals/fx_catalog.gd (vfx_voice.py), so
it sounds the way it looks; after a re-run, tools/sfx_gen/distinct.py --max
0.9 checks that no two ability sounds came out alike.
"""
import os
import re
import sys
import numpy as np
from synth import *  # noqa: F401,F403
import build
import synth
import vfx_voice

SLOTS = ["q", "w", "e", "r", "attack", "death"]
## Ability casts (and the second-form casts cq..cr) that get a VFX-matched layer.
VOICED_SLOTS = {"q", "w", "e", "r", "cq", "cw", "ce", "cr"}


def cast_key(cid, name):
    """The (fx_catalog recipe key, SLOTS slot) of a bespoke sound that is an
    ability cast, or None for attacks, deaths and passives. Covers the plain
    and second-form slots, the Drone Druid's per-brood casts (r1..e3, own
    recipes) and Zerus's two Phase Change casts (r_condense / r_release, which
    core/audio.gd plays in place of zerus_r)."""
    if name in VOICED_SLOTS:
        return f"{cid}:{name.upper()}", name[-1]
    if len(name) == 2 and name[0] in "qwer" and name[1] in "123":
        return f"{cid}:{name.upper()}", name[0]
    if cid == "zerus" and name in ("r_condense", "r_release"):
        return "zerus:R", "r"
    return None


# ------------------------------------------------------------------ motifs
# Each takes the profile and a strength (0.5 for attacks, 1 for casts, 1.5
# for ultimates and deaths) and returns a short layer.

def m_chains(P, s):  # Ballast: heavy cargo chains
    out = []
    for k, t in enumerate([0.0, 0.07, 0.16]):
        out.append(at(fm(170 + 40 * k, 2.76, 5 * perc(int(SR * 0.22), decay=0.03), 0.22) * perc(int(SR * 0.22), decay=0.07), t))
    return mix(*out) * 0.7


def m_bloom(P, s):  # Bloom: organic bloop, leafy rustle
    d = 0.35
    n = int(SR * d)
    f = 420 * (1 + 0.35 * np.sin(np.linspace(0, 3 * np.pi, n))) * np.linspace(1.4, 0.9, n)
    bloop = osc(f, shape="sine") * env(n, 0.01, 0.2, 0.2, 0.12)
    leaf = bandpass(noise(d), 3000, 8000) * env(n, 0.05, 0.1, 0.3, 0.2) * 0.25
    return mix(bloop, leaf)


def m_charge(P, s):  # Breach: breaching-charge countdown beeps then crack
    beeps = mix(*[at(osc(1760, 0.04, "square", 0.5) * perc(int(SR * 0.04), decay=0.015), t) for t in (0.0, 0.07, 0.12)])
    crack = lp2(noise(0.25), sweep(7000, 500, 0.25)) * perc(int(SR * 0.25), decay=0.05)
    return mix(lp2(beeps, 4000) * 0.4, at(crack, 0.16))


def m_door(P, s):  # Bulkhead: pneumatic hiss and door thud
    hiss = bandpass(noise(0.3), 2500, 9000) * env(int(SR * 0.3), 0.005, 0.25, 0.0, 0.04) * 0.5
    thud = drive(osc(sweep(110, 45, 0.3), shape="sine"), 2.5) * perc(int(SR * 0.3), decay=0.08)
    return mix(hiss, at(thud, 0.12))


def m_chorus(P, s):  # Chorus: data chirps from a comms AI
    rng_l = np.random.default_rng(11)
    out = []
    for k in range(7):
        f = rng_l.choice([1320, 1760, 1980, 2640, 2200])
        out.append(at(osc(f, 0.025, "sine") * perc(int(SR * 0.025), decay=0.01), k * 0.03))
    vox = sum(osc(f, 0.3, "saw") for f in (440, 443, 660, 664))
    vox = bandpass(vox, 600, 2400) * env(int(SR * 0.3), 0.03, 0.15, 0.3, 0.1) * 0.15
    return mix(*out, vox)


def m_magnet(P, s):  # Coil: magnetic hum with tremolo and a snap
    d = 0.35
    n = int(SR * d)
    hum = osc(60, d, "saw") * (0.5 + 0.5 * np.sin(phase(np.full(n, 22.0)))) * env(n, 0.02, 0.2, 0.4, 0.1)
    snap = crush(highpass(noise(0.04), 2000), 5, 2) * perc(int(SR * 0.04), decay=0.008)
    return mix(lp2(hum, 900) * 0.7, at(snap, 0.2) * 0.6)


def m_solar(P, s):  # Corona: solar roar and a high shimmer
    d = 0.5
    n = int(SR * d)
    roar = lp2(noise(d), 900) * env(n, 0.12, 0.2, 0.4, 0.2)
    shim = sum(osc(f, d, "sine") for f in (2637, 3136, 3951)) * env(n, 0.1, 0.2, 0.3, 0.2) * 0.07
    return mix(roar * 0.8, shim)


def m_rail(P, s):  # Beepis: rail-gun chirp and courier engine whine
    chirp = osc(sweep(4000, 1200, 0.06), shape="square", pw=0.3) * perc(int(SR * 0.06), decay=0.02)
    whine = osc(sweep(900, 1400, 0.3), shape="saw") * env(int(SR * 0.3), 0.02, 0.2, 0.2, 0.08)
    return mix(lp2(chirp, 6000) * 0.5, lp2(whine, 2500) * 0.18)


def m_reactor(P, s):  # Flashpoint: reactor sizzle and crackle
    d = 0.4
    n = int(SR * d)
    rng_l = np.random.default_rng(5)
    clicks = np.zeros(n)
    idx = rng_l.choice(n, 40, replace=False)
    clicks[idx] = rng_l.uniform(-1, 1, 40)
    clicks = highpass(clicks, 1500) * env(n, 0.005, 0.2, 0.3, 0.15) * 3
    hum = lp2(osc(100, d, "saw") + osc(150, d, "saw"), 700) * env(n, 0.02, 0.2, 0.3, 0.15) * 0.3
    return mix(clicks, hum)


def m_glass(P, s):  # Glass: phase-knife glass shards
    parts = [at(fm(f, 3.17, 2.5, 0.2) * perc(int(SR * 0.2), decay=0.05), t)
             for f, t in [(2900, 0.0), (3700, 0.03), (2300, 0.07)]]
    return mix(*parts) * 0.5


def m_mech(P, s):  # Regolith: mining-mech servo and rock crunch
    d = 0.35
    servo = osc(sweep(180, 360, d), shape="square", pw=0.4) * env(int(SR * d), 0.03, 0.2, 0.3, 0.1)
    crunch = crush(lp2(noise(0.18), 2000), 4, 6) * perc(int(SR * 0.18), decay=0.05)
    return mix(lp2(servo, 1200) * 0.3, at(crunch, 0.15) * 0.8)


def m_pirate(P, s):  # Ion: radio static and a tuning sweep
    d = 0.35
    n = int(SR * d)
    gate = (np.sin(phase(np.full(n, 31.0))) > 0.3).astype(float)
    static = bandpass(noise(d), 1500, 5000) * gate * env(n, 0.01, 0.2, 0.3, 0.1) * 0.5
    tune = osc(sweep(600, 2400, d), shape="sine") * env(n, 0.01, 0.2, 0.3, 0.1) * 0.25
    return mix(static, tune)


def m_alarm(P, s):  # Cordon: security two-tone
    a = osc(988, 0.09, "square", 0.5) * env(int(SR * 0.09), 0.003, 0.03, 0.6, 0.02)
    b = osc(740, 0.09, "square", 0.5) * env(int(SR * 0.09), 0.003, 0.03, 0.6, 0.02)
    return lp2(mix(a, at(b, 0.1)), 3000) * 0.35


def m_horn(P, s):  # Keel: escort ship horn
    d = 0.45
    n = int(SR * d)
    horn = lp2(osc(98, d, "saw") + osc(147, d, "saw") + osc(98.6, d, "saw"), 900) * env(n, 0.04, 0.2, 0.6, 0.15)
    return horn * 0.45


def m_rotor(P, s):  # Kite: drone rotor buzz
    d = 0.4
    n = int(SR * d)
    buzz = osc(sweep(140, 210, d), shape="square", pw=0.2) * (0.6 + 0.4 * np.sin(phase(np.full(n, 45.0))))
    return lp2(buzz, 1800) * env(n, 0.03, 0.2, 0.4, 0.12) * 0.35


def m_medical(P, s):  # Lumen: medical monitor beeps
    return mix(*[at(osc(1046, 0.07, "sine") * env(int(SR * 0.07), 0.003, 0.02, 0.7, 0.02), t) for t in (0.0, 0.12)]) * 0.45


def m_core(P, s):  # Monolith: walking station core, deep sub hum
    d = 0.6
    n = int(SR * d)
    sub = (osc(41, d, "sine") + 0.4 * osc(82, d, "sine") + 0.15 * osc(123, d, "tri")) * env(n, 0.06, 0.3, 0.5, 0.2)
    return drive(sub, 1.8) * 0.8


def m_void(P, s):  # Null: reversed void swell
    d = 0.35
    n = int(SR * d)
    sw = lp2(noise(d), sweep(300, 5000, d)) * np.linspace(0, 1, n) ** 3
    tone = osc(sweep(80, 160, d), shape="sine") * np.linspace(0, 1, n) ** 2 * 0.5
    return mix(sw, tone)


def m_suit(P, s):  # Astronaut: suit radio chirp and an oxygen hiss
    chirp = mix(*[at(V(P, f, 0.05) * perc(int(SR * 0.05), decay=0.02) * 0.5, i * 0.06) for i, f in enumerate([1800, 2400])])
    hiss = bandpass(noise(0.25), 3000, 9000) * env(int(SR * 0.25), 0.02, 0.08, 0.3, 0.12) * 0.25
    return mix(chirp, at(hiss, 0.1)) * s


def m_winch(P, s):  # Goobler: tether winch ratchet and a maneuvering-jet puff
    clicks = mix(*[at(N(P, 0.015) * perc(int(SR * 0.015), decay=0.003) * (1 - k / 8), k * 0.028) for k in range(6)])
    puff = bandpass(noise(0.2), 600, 3500) * env(int(SR * 0.2), 0.01, 0.05, 0.3, 0.1) * 0.35
    return mix(clicks * 0.7, at(puff, 0.12)) * s


def m_ice(P, s):  # Rime: ice crackle and crystal pings
    rng_l = np.random.default_rng(3)
    pings = [at(fm(f, 4.0, 1.2, 0.18) * perc(int(SR * 0.18), decay=0.05), t)
             for f, t in zip(rng_l.uniform(2500, 4200, 4), [0, 0.04, 0.09, 0.15])]
    crack = crush(highpass(noise(0.12), 4000), 6, 2) * perc(int(SR * 0.12), decay=0.025)
    return mix(*pings, crack * 0.6) * 0.5


def m_rivet(P, s):  # Rivet: pneumatic rivet gun clatter
    hits = [at(fm(420, 1.41, 3, 0.04) * perc(int(SR * 0.04), decay=0.01) + lp2(noise(0.04), 3000) * perc(int(SR * 0.04), decay=0.006), k * 0.045) for k in range(5)]
    return mix(*hits) * 0.5


def m_tug(P, s):  # Salvor: tug engine chug
    d = 0.45
    n = int(SR * d)
    pulse = (np.sin(phase(np.full(n, 14.0))) > 0.0).astype(float)
    eng = lp2(osc(55, d, "saw") * pulse, 500) * env(n, 0.03, 0.2, 0.5, 0.1)
    return drive(eng, 2) * 0.55


def m_torch(P, s):  # Shear: cutting-torch hiss and metal scrape
    d = 0.35
    n = int(SR * d)
    hiss = bandpass(noise(d), 4000, 10000) * env(n, 0.02, 0.1, 0.6, 0.08) * 0.5
    scrape = fm(sweep(1300, 900, d), 1.33, 3.0, None) * env(n, 0.02, 0.2, 0.2, 0.1) * 0.15
    return mix(hiss, scrape)


def m_sentry(P, s):  # Vesper: sentry servo and click-clack
    whir = lp2(osc(sweep(300, 500, 0.15), shape="square", pw=0.3), 1500) * env(int(SR * 0.15), 0.01, 0.1, 0.3, 0.03) * 0.3
    clack = mix(*[at(bandpass(noise(0.02), 1500, 5000) * perc(int(SR * 0.02), decay=0.004), t) for t in (0.17, 0.22)])
    return mix(whir, clack)


def m_dusk(P, s):  # Wane: a dimming low hum and a falling star chime
    d = 0.5
    n = int(SR * d)
    hum = lp2(osc(sweep(220, 110, d), shape="tri"), 900) * env(n, 0.05, 0.2, 0.5, 0.2) * 0.4
    chime = fm(sweep(2600, 1800, 0.3), 2.0, 1.4, None) * perc(int(SR * 0.3), decay=0.08) * 0.25
    return mix(hum, at(chime, 0.06))


def m_crystal(P, s):  # Vigil: ringing crystal shards and a held glass tone
    rng_l = np.random.default_rng(11)
    pings = [at(fm(f, 1.5, 0.8, 0.3) * perc(int(SR * 0.3), decay=0.1), t)
             for f, t in zip(rng_l.uniform(1200, 2000, 3), [0, 0.05, 0.11])]
    return mix(*pings) * 0.5


def m_static(P, s):  # Hush: radio static that cuts to silence
    d = 0.3
    n = int(SR * d)
    st = crush(bandpass(noise(d), 1500, 7000), 4, 4) * env(n, 0.005, 0.15, 0.6, 0.01) * 0.5
    gate = (np.arange(n) < int(n * 0.8)).astype(float)
    return st * gate


def m_grit(P, s):  # Spall: cracking stone and a rattle of shrapnel
    crack = lp2(noise(0.08), 2500) * perc(int(SR * 0.08), decay=0.015) * 1.2
    rattle = mix(*[at(bandpass(noise(0.03), 2000, 6000) * perc(int(SR * 0.03), decay=0.008), t) for t in (0.06, 0.1, 0.13, 0.17)])
    return mix(crack, rattle * 0.6)


def m_slag(P, s):  # Crucible: bubbling molten slag and a quench hiss
    d = 0.5
    n = int(SR * d)
    bub = mix(*[at(osc(sweep(f, f * 1.8, 0.06), shape="sine") * perc(int(SR * 0.06), decay=0.02), t)
                for f, t in [(90, 0.0), (120, 0.09), (80, 0.17), (110, 0.26)]]) * 0.6
    hiss = highpass(noise(d), 3500) * env(n, 0.1, 0.1, 0.4, 0.25) * 0.3
    return mix(bub, hiss)


def m_starlight(P, s):  # Lodestar: a bright rising star chime over a soft pad
    d = 0.45
    n = int(SR * d)
    pad = osc(sweep(440, 660, d), shape="sine") * env(n, 0.04, 0.15, 0.5, 0.2) * 0.25
    chimes = mix(*[at(fm(f, 2.0, 0.9, 0.25) * perc(int(SR * 0.25), decay=0.07), t)
                   for f, t in [(1760, 0.0), (2200, 0.07), (2640, 0.14)]]) * 0.3
    return mix(pad, chimes)


def m_entangle(P, s):  # Ansible: two paired pings answering each other
    d = 0.36
    a = fm(np.full(int(SR * 0.12), 1320.0), 1.5, 1.2) * perc(int(SR * 0.12), decay=0.03)
    b = fm(np.full(int(SR * 0.12), 1980.0), 1.5, 1.2) * perc(int(SR * 0.12), decay=0.03)
    hum = osc(np.full(int(SR * d), 220.0), shape="sine") * (0.5 + 0.5 * np.sin(phase(np.full(int(SR * d), 7.0)))) \
        * env(int(SR * d), 0.03, 0.15, 0.4, 0.12) * 0.15
    return mix(at(a, 0.0), at(b, 0.11), at(a * 0.6, 0.22), hum) * 0.45


def m_carrier(P, s):  # Cadence: a plucked carrier string over a tuning whistle
    d = 0.4
    n = int(SR * d)
    pluck = mix(*[at(osc(np.full(int(SR * 0.3), f), shape="tri") * perc(int(SR * 0.3), decay=0.08), t)
                  for f, t in [(880, 0.0), (1108, 0.05), (1318, 0.1)]]) * 0.35
    whistle = osc(sweep(2400, 2700, d), shape="sine") * env(n, 0.05, 0.15, 0.3, 0.15) * 0.08
    return mix(pluck, whistle)


def m_orbits(P, s):  # Orrery: clockwork ticks and a slow brass orbit hum
    d = 0.42
    n = int(SR * d)
    ticks = mix(*[at(bandpass(noise(0.015), 3000, 7000) * perc(int(SR * 0.015), decay=0.003), t)
                  for t in (0.0, 0.07, 0.14, 0.21, 0.28)]) * 0.5
    hum = fm(sweep(330, 360, d), 2.0, 0.6) * env(n, 0.05, 0.2, 0.4, 0.15) * 0.18
    return mix(ticks, hum)


def m_drones(P, s):  # Corvid: a swarm of tiny rotors buzzing past
    d = 0.35
    n = int(SR * d)
    buzz = mix(*[at(osc(sweep(f, f * 1.3, 0.2), shape="square", pw=0.2) * env(int(SR * 0.2), 0.01, 0.05, 0.5, 0.08), t)
                 for f, t in [(180, 0.0), (210, 0.04), (240, 0.09), (195, 0.13)]])
    return lp2(buzz, 2200) * 0.35


def m_dock(P, s):  # Drydock: a heavy clamp, a gantry groan and a weld hiss
    clamp = lp2(noise(0.06), 900) * perc(int(SR * 0.06), decay=0.02) * 1.3
    groan = lp2(osc(sweep(90, 60, 0.35), shape="saw"), 600) * env(int(SR * 0.35), 0.02, 0.1, 0.5, 0.15) * 0.4
    weld = highpass(noise(0.2), 4000) * env(int(SR * 0.2), 0.01, 0.05, 0.5, 0.1) * 0.25
    return mix(clamp, at(groan, 0.03), at(weld, 0.12))


def m_comet(P, s):  # Comet: an icy rushing tail with crystal ticks
    d = 0.4
    n = int(SR * d)
    rush = bandpass(noise(d), 2500, 9000) * np.linspace(1, 0, n) ** 1.5 * 0.35
    ticks = mix(*[at(osc(f, 0.05, shape="tri") * perc(int(SR * 0.05), decay=0.012), t)
                  for f, t in [(3520, 0.0), (2960, 0.05), (4180, 0.11), (3320, 0.18)]]) * 0.3
    return mix(rush, ticks)


def m_field(P, s):  # Magnetar: a humming field line bending, a magnetic warble
    d = 0.45
    n = int(SR * d)
    wob = 1 + 0.4 * np.sin(phase(np.full(n, 9.0)))
    hum = lp2(osc(sweep(120, 70, d) * wob, shape="saw"), 900) * env(n, 0.03, 0.15, 0.5, 0.2) * 0.35
    zing = fm(sweep(900, 1500, d), 1.41, 2.0) * env(n, 0.05, 0.1, 0.3, 0.2) * 0.15
    return mix(hum, zing)


def m_survey(P, s):  # Meridian: a surveyor's two-tone sighting ping and a pen scratch
    ping = mix(osc(1318, 0.18, shape="sine") * perc(int(SR * 0.18), decay=0.06),
               at(osc(1760, 0.22, shape="sine") * perc(int(SR * 0.22), decay=0.08), 0.09)) * 0.35
    scratch = bandpass(noise(0.14), 3000, 7000) * env(int(SR * 0.14), 0.02, 0.05, 0.4, 0.05) * 0.2
    return mix(ping, at(scratch, 0.04))
def m_comms(P, s):  # Capcom: a radio squelch, a two-tone comm chirp and static
    d = 0.32
    n = int(SR * d)
    squelch = bandpass(noise(0.07), 1500, 5000) * perc(int(SR * 0.07), decay=0.02) * 0.6
    chirp = mix(at(osc(1180, 0.06, "sine") * perc(int(SR * 0.06), decay=0.03), 0.06),
                at(osc(1560, 0.07, "sine") * perc(int(SR * 0.07), decay=0.03), 0.12)) * 0.45
    hiss = bandpass(noise(d), 2500, 6000) * env(n, 0.02, 0.05, 0.3, 0.15) * 0.12
    return mix(squelch, chirp, hiss)


def m_debris(P, s):  # Accretor: loose hull plates clattering into orbit
    rng_d = np.random.default_rng(23)
    hits = []
    for k, t in enumerate(np.sort(rng_d.uniform(0.0, 0.28, 6))):
        f = float(rng_d.choice([340, 420, 510, 610, 280]))
        hits.append(at(fm(np.full(int(SR * 0.12), f), 2.31, 3 * perc(int(SR * 0.12), decay=0.02)) * perc(int(SR * 0.12), decay=0.04) * (0.6 - k * 0.05), float(t)))
    hum = osc(sweep(70, 55, 0.35), shape="sine") * env(int(SR * 0.35), 0.05, 0.1, 0.5, 0.15) * 0.3
    return mix(mix(*hits), hum)


def m_rover(P, s):  # Rover: a servo whine and gravel crunching under wheels
    d = 0.36
    n = int(SR * d)
    servo = lp2(osc(sweep(420, 780, d), shape="square", pw=0.3), 2400) * env(n, 0.03, 0.1, 0.4, 0.12) * 0.25
    crunch = mix(*[at(lp2(noise(0.04), 2200) * perc(int(SR * 0.04), decay=0.012) * 0.7, t) for t in (0.0, 0.07, 0.15, 0.22, 0.29)])
    return mix(servo, crunch)
def m_molten(P, s):  # Perihelion: a close solar roar with a hot metal ring
    d = 0.45
    n = int(SR * d)
    roar = lp2(noise(d), sweep(600, 2200, d)) * env(n, 0.03, 0.15, 0.6, 0.2) * 0.45
    ring = fm(sweep(520, 380, d), 1.41, 1.2, None) * perc(n, decay=0.15) * 0.25
    return mix(roar, at(ring, 0.04))


def m_blade(P, s):  # Equinox: twin blades ringing in two balanced tones
    d = 0.4
    tones = [at(fm(f, 2.0, 0.6, 0.35) * perc(int(SR * 0.35), decay=0.12) * 0.3, t)
             for f, t in [(1320, 0.0), (1320 * 1.5, 0.04)]]
    scrape = bandpass(noise(0.08), 3000, 9000) * perc(int(SR * 0.08), decay=0.02) * 0.4
    return mix(scrape, *tones)


def m_thruster(P, s):  # Parsec: a riot-shield clank and a thruster boom
    d = 0.5
    n = int(SR * d)
    clank = drive(osc(sweep(260, 140, 0.12), shape="square", pw=0.3), 2) * perc(int(SR * 0.12), decay=0.03) * 0.35
    boom = lp2(noise(d), sweep(1800, 250, d)) * env(n, 0.005, 0.1, 0.5, 0.25) * 0.5
    return mix(clank, at(boom, 0.05))
def m_buoy(P, s):  # Lagrange: a marker-buoy bell and a low gyroscope hum
    d = 0.55
    n = int(SR * d)
    bell = mix(fm(np.full(n, 620.0 * P["pitch"] * 2), 2.76, 1.2, 0.5) * perc(n, decay=0.18) * 0.22,
               osc(np.full(n, 930.0 * P["pitch"] * 2), shape="sine") * perc(n, decay=0.12) * 0.12)
    hum = osc(sweep(55, 75, d), shape="tri") * env(n, 0.05, 0.2, 0.5, 0.25) * 0.35
    return mix(hum, bell)


def m_nightblade(P, s):  # Sable: a thin blade ring and a muffled cloak rustle
    d = 0.3
    n = int(SR * d)
    ring = fm(np.full(n, 2400.0), 1.41, 0.7, 0.2) * perc(n, decay=0.06) * 0.25
    cloak = bandpass(noise(d), 300, 1400) * env(n, 0.03, 0.08, 0.4, 0.12) * 0.35
    return mix(ring, cloak)


def m_filings(P, s):  # Ferrite: iron filings rattling into a magnetic hum
    d = 0.4
    n = int(SR * d)
    rattle = mix(*[at(bandpass(noise(0.03), 2000, 6000) * perc(int(SR * 0.03), decay=0.008) * 0.6, k * 0.022) for k in range(10)])
    hum = osc(np.full(n, 60.0 * P["pitch"]), shape="saw") * (0.6 + 0.4 * np.sin(np.linspace(0, 40, n))) * env(n, 0.05, 0.1, 0.6, 0.15) * 0.2
    return mix(rattle * 0.5, lp2(hum, 700))


def m_doppler(P, s):  # Redshift: a tone that slides down as it passes, with a ghost echo
    d = 0.35
    n = int(SR * d)
    pass_by = osc(sweep(1400, 520, d), shape="sine") * env(n, 0.02, 0.1, 0.5, 0.15) * 0.3
    ghost = at(osc(sweep(1400, 520, d), shape="sine") * env(n, 0.02, 0.1, 0.5, 0.15) * 0.12, 0.09)
    return mix(pass_by, ghost)


def m_icebelt(P, s):  # Oort: slow grinding ice and a low glacial creak, shards chiming
    d = 0.4
    n = int(SR * d)
    creak = lp2(V(P, sweep(70, 55, d)) * (1 + 0.5 * np.sin(phase(np.full(n, 23.0)))), 900) * env(n, 0.05, 0.2, 0.3, 0.1) * 0.5
    chimes = mix(*[at(fm(f, 3.5, 1.0, 0.22) * perc(int(SR * 0.22), decay=0.07), t)
                   for f, t in ((1900, 0.0), (2400, 0.08), (2150, 0.17))])
    grind = bandpass(noise(d), 1200, 4000) * env(n, 0.1, 0.1, 0.2, 0.15) * 0.2
    return mix(creak, chimes * 0.35, grind) * s


def m_storm(P, s):  # Gyre: a rising gale and distant rolling thunder
    d = 0.5
    n = int(SR * d)
    gale = bandpass(noise(d), sweep(300, 1400, d), sweep(1500, 4500, d)) * env(n, 0.15, 0.2, 0.4, 0.15) * 0.7
    thunder = lp2(noise(d), 260) * env(n, 0.01, 0.05, 0.4, 0.3)
    thunder = drive(thunder * 3.0, 1.5) * 0.45
    return mix(gale, at(thunder, 0.1)) * s


def m_burn(P, s):  # Cinder: a roaring re-entry burn with crackling embers
    d = 0.32
    n = int(SR * d)
    roar = lp2(noise(d), sweep(800, 3200, d)) * env(n, 0.02, 0.12, 0.4, 0.12) * 0.6
    rng_l = np.random.default_rng(29)
    crackle = mix(*[at(highpass(noise(0.01), 3000) * perc(int(SR * 0.01), decay=0.002), t) for t in rng_l.uniform(0.0, d - 0.02, 14)])
    return mix(roar, crackle * 0.7) * s


def m_chrono(P, s):  # Tachyon: a fast clock tick that stutters and a reversed shimmer
    ticks = mix(*[at(bandpass(noise(0.012), 3000, 8000) * perc(int(SR * 0.012), decay=0.003) * (0.9 - k * 0.12), t)
                  for k, t in enumerate([0.0, 0.05, 0.1, 0.13, 0.16])])
    d = 0.3
    n = int(SR * d)
    shimmer = fm(sweep(1800, 2600, d), 1.5, 1.2) * np.linspace(0, 1, n) ** 3 * 0.18
    return mix(ticks * 0.8, shimmer)


def m_clockwork(P, s):  # Epoch: a brass escapement tick-tock with a small glassy ping
    tick = fm(np.full(int(SR * 0.03), 2200.0), 3.7, 3.0) * perc(int(SR * 0.03), decay=0.006)
    tock = fm(np.full(int(SR * 0.03), 1500.0), 3.7, 3.0) * perc(int(SR * 0.03), decay=0.007)
    ping = _epoch_bell(2640, 0.25, 0.08) * 0.25
    return mix(tick * 0.6, at(tock * 0.5, 0.11), at(ping, 0.02))


def m_corona(P, s):  # Umbra: a low eclipse hum with a bright gold shimmer on top
    d = 0.3
    hum = osc(np.full(int(SR * d), 70.0), shape="sine") * env(int(SR * d), 0.03, 0.1, 0.6, 0.12) * 0.5
    shim = fm(np.full(int(SR * d), 2400.0), 1.5, 0.8) * env(int(SR * d), 0.02, 0.1, 0.4, 0.12) * 0.12
    return mix(hum, shim)


def m_scrap(P, s):  # Kessler: tumbling scrap clinks with a magnetic hum
    clink = lambda f, g: fm(np.full(int(SR * 0.09), f), 2.7, 1.2) * perc(int(SR * 0.09), decay=0.025) * g
    hum = osc(np.full(int(SR * 0.25), 120.0), shape="saw") * env(int(SR * 0.25), 0.02, 0.1, 0.5, 0.1) * 0.06
    return mix(hum, clink(2100.0, 0.35), at(clink(2900.0, 0.28), 0.07), at(clink(1700.0, 0.25), 0.15))
def m_designator(P, s):  # Payload: a laser designator lock chirp and an uplink blip from orbit
    n = int(SR * 0.12)
    chirp = osc(sweep(1800, 3600, 0.12), shape="sine") * env(n, 0.003, 0.05, 0.4, 0.04) * 0.5
    blip = osc(np.full(int(SR * 0.05), 4200.0), shape="square", pw=0.3) * env(int(SR * 0.05), 0.002, 0.02, 0.5, 0.02) * 0.15
    return mix(chirp, at(blip, 0.13), at(blip * 0.7, 0.2))


def m_reentry(P, s):  # Drogue: a scorching re-entry rush with ember crackle and chute cloth flap
    d = 0.35
    rush = bandpass(noise(d), sweep(600, 2400, d), sweep(2500, 7000, d)) * env(int(SR * d), 0.02, 0.15, 0.4, 0.12) * 0.45
    crackle = mix(*[at(bandpass(noise(0.012), 3000, 9000) * perc(int(SR * 0.012), decay=0.003) * 0.4, 0.03 + 0.041 * k + 0.013 * (k % 3)) for k in range(7)])
    flap = lp2(noise(0.08), 900) * perc(int(SR * 0.08), decay=0.02) * 0.5
    return mix(rush, crackle, at(flap, 0.26))


def m_cargo(P, s):  # Stowaway: a hollow crate knock and a soft cloth rustle
    knock = mix(osc(sweep(320, 180, 0.09), shape="sine") * perc(int(SR * 0.09), decay=0.03) * 0.5,
                bandpass(noise(0.05), 500, 2500) * perc(int(SR * 0.05), decay=0.012) * 0.35)
    rustle = bandpass(noise(0.18), 2500, 8000) * env(int(SR * 0.18), 0.02, 0.06, 0.4, 0.08) * 0.18
    return mix(knock, at(rustle, 0.05))


def _epoch_bell(f, d, decay):
    """A struck bell at fundamental f: inharmonic partials, the high ones
    dying first, so it rings rather than beeps."""
    n = int(SR * d)
    parts = [(0.5, 0.35, 1.6), (1.0, 1.0, 1.0), (1.19, 0.5, 0.8), (1.56, 0.35, 0.6),
             (2.0, 0.45, 0.5), (2.66, 0.25, 0.35), (3.01, 0.18, 0.3), (4.1, 0.1, 0.2)]
    return sum(osc(f * r, d, "sine") * a * perc(n, decay=decay * k) for r, a, k in parts)


def m_quasar(P, s):  # Quasar: a deep core throb with twin jets hissing off it
    d = 0.4
    n = int(SR * d)
    throb = osc(np.full(n, 55.0 * P["pitch"] * 2), shape="sine") * (0.6 + 0.4 * np.sin(np.linspace(0, 2 * np.pi * 6, n))) * env(n, 0.03, 0.1, 0.6, 0.2) * 0.45
    jets = bandpass(noise(d), 2500, 7000) * env(n, 0.02, 0.1, 0.5, 0.2) * 0.25
    return mix(throb, jets)


def m_sunmoon(P, s):  # Solstice: a warm bright bell answered by a cool low one
    d = 0.4
    sun = fm(np.full(int(SR * d), 1320.0), 2.0, 1.0) * perc(int(SR * d), decay=0.12) * 0.3
    moon = osc(np.full(int(SR * d), 330.0), shape="sine") * perc(int(SR * d), decay=0.18) * 0.3
    return mix(sun, at(moon, 0.09))


def m_prism(P, s):  # Photon: a glassy lens chime and a bright light hum
    d = 0.35
    n = int(SR * d)
    chime = mix(*[at(fm(f, 3.5, 0.6, 0.22) * perc(int(SR * 0.22), decay=0.06), t)
                  for f, t in [(2637, 0.0), (3520, 0.04)]]) * 0.3
    hum = osc(sweep(880, 1320, d), shape="sine") * env(n, 0.02, 0.1, 0.4, 0.15) * 0.18
    return mix(chime, hum)


def m_glare(P, s):  # Albedo: a polished plate ringing like struck mirror steel
    d = 0.5
    n = int(SR * d)
    ring = fm(np.full(n, 740.0), 2.76, 2.0 * perc(n, decay=0.08)) * perc(n, decay=0.22) * 0.35
    shine = highpass(noise(d), 6000) * env(n, 0.002, 0.08, 0.15, 0.2) * 0.18
    return mix(ring, shine)


def m_haze(P, s):  # Mirage: a wavering heat-shimmer pad and a whisper of sand
    d = 0.5
    n = int(SR * d)
    wav = 1 + 0.02 * np.sin(phase(np.full(n, 5.5)))
    pad = (osc(660.0 * wav, shape="sine") + osc(667.0 * wav, shape="sine")) * env(n, 0.08, 0.15, 0.5, 0.2) * 0.16
    sand = bandpass(noise(d), 3000, 8000) * env(n, 0.1, 0.1, 0.3, 0.25) * 0.15
    return mix(pad, sand)


def m_alpine(P, s):  # Summit: an ice-axe pick ringing off rock and a crunch of packed snow
    d = 0.35
    n = int(SR * d)
    ring = fm(np.full(n, 1850.0), 2.41, 1.6 * perc(n, decay=0.05)) * perc(n, decay=0.09) * 0.22
    snow = lp2(bandpass(noise(0.2), 900, 5000), 4500) * env(int(SR * 0.2), 0.01, 0.06, 0.3, 0.08) * 0.45
    return mix(ring, at(snow, 0.02)) * min(s, 1.2)
def m_smg(P, s):  # Strafe: a mag slapping home, a bolt click and brass casings tinkling down
    slap = mix(bandpass(noise(0.03), 900, 4000) * perc(int(SR * 0.03), decay=0.006),
               fm(np.full(int(SR * 0.05), 380.0), 1.41, 2.0) * perc(int(SR * 0.05), decay=0.012) * 0.4)
    bolt = bandpass(noise(0.02), 2500, 8000) * perc(int(SR * 0.02), decay=0.003) * 0.7
    brass = mix(*[at(fm(np.full(int(SR * 0.06), f), 2.76, 1.2) * perc(int(SR * 0.06), decay=0.015) * (0.22 - 0.04 * k), 0.09 + 0.045 * k + 0.01 * (k % 2))
                  for k, f in enumerate([5200.0, 4700.0, 5600.0, 4400.0])])
    return mix(slap, at(bolt, 0.05), brass)


# ------------------------------------------------------------------ profiles
# pitch: multiplies every tone; wave: base timbre; fmr: FM ratio when wave is
# "fm"; grit: bit depth for digital crunch (0 = clean); band: noise color;
# tail: echo amount; motif: signature layer; mg: motif level.

PROFILES = {
    "perihelion": dict(pitch=0.9, wave="saw", band=(500, 3500), grit=0, tail=0.35, motif=m_molten, mg=0.9),
    "equinox":  dict(pitch=1.25, wave="fm", fmr=2.0, band=(2500, 9000), grit=0, tail=0.3, motif=m_blade, mg=0.9),
    "lagrange": dict(pitch=0.6, wave="tri", band=(200, 1800), grit=0, tail=0.4, motif=m_buoy, mg=0.7),
    "parsec":   dict(pitch=0.7, wave="square", band=(300, 2500), grit=4, tail=0.3, motif=m_thruster, mg=0.9),
    "ballast":  dict(pitch=0.6, wave="saw", band=(300, 2500), grit=0, tail=0.25, motif=m_chains, mg=0.8),
    "bloom":    dict(pitch=1.1, wave="sine", band=(2000, 7000), grit=0, tail=0.35, motif=m_bloom, mg=0.8),
    "breach":   dict(pitch=0.75, wave="square", band=(800, 5000), grit=6, tail=0.2, motif=m_charge, mg=0.9),
    "bulkhead": dict(pitch=0.65, wave="tri", band=(500, 4000), grit=0, tail=0.3, motif=m_door, mg=0.8),
    "chorus":   dict(pitch=1.2, wave="fm", fmr=1.5, band=(2500, 8000), grit=7, tail=0.35, motif=m_chorus, mg=0.8),
    "coil":     dict(pitch=0.85, wave="fm", fmr=0.5, band=(600, 3500), grit=0, tail=0.2, motif=m_magnet, mg=0.8),
    "corona":   dict(pitch=0.95, wave="saw", band=(400, 3000), grit=0, tail=0.4, motif=m_solar, mg=0.9),
    "beepis":     dict(pitch=1.3, wave="square", band=(2500, 8000), grit=0, tail=0.15, motif=m_rail, mg=0.8),
    "flashpoint":    dict(pitch=1.0, wave="saw", band=(1500, 6000), grit=5, tail=0.25, motif=m_reactor, mg=0.9),
    "glass":    dict(pitch=1.5, wave="fm", fmr=3.17, band=(3000, 10000), grit=0, tail=0.3, motif=m_glass, mg=0.9),
    "regolith":   dict(pitch=0.55, wave="square", band=(300, 2000), grit=5, tail=0.2, motif=m_mech, mg=0.9),
    "ion":      dict(pitch=1.15, wave="fm", fmr=2.41, band=(1500, 5000), grit=5, tail=0.25, motif=m_pirate, mg=0.8),
    "cordon":  dict(pitch=0.8, wave="tri", band=(1000, 5000), grit=0, tail=0.25, motif=m_alarm, mg=0.8),
    "keel":     dict(pitch=0.7, wave="saw", band=(400, 3000), grit=0, tail=0.35, motif=m_horn, mg=0.8),
    "kite":     dict(pitch=1.25, wave="square", band=(1200, 5000), grit=6, tail=0.2, motif=m_rotor, mg=0.9),
    "lumen":    dict(pitch=1.35, wave="sine", band=(3000, 9000), grit=0, tail=0.35, motif=m_medical, mg=0.8),
    "monolith": dict(pitch=0.45, wave="fm", fmr=1.0, band=(200, 1500), grit=0, tail=0.4, motif=m_core, mg=0.9),
    "null":     dict(pitch=0.9, wave="fm", fmr=0.71, band=(200, 2500), grit=4, tail=0.45, motif=m_void, mg=0.9),
    "rime":     dict(pitch=1.4, wave="tri", band=(4000, 10000), grit=0, tail=0.35, motif=m_ice, mg=0.9),
    "rivet":    dict(pitch=0.9, wave="square", band=(800, 4000), grit=0, tail=0.15, motif=m_rivet, mg=0.9),
    "goobler":  dict(pitch=0.8, wave="saw", band=(700, 4500), grit=4, tail=0.25, motif=m_winch, mg=0.85),
    "lodestar": dict(pitch=1.25, wave="sine", band=(2500, 9000), grit=0, tail=0.4, motif=m_starlight, mg=0.85),
    "corvid":   dict(pitch=1.15, wave="square", band=(1500, 6000), grit=5, tail=0.15, motif=m_drones, mg=0.9),
    "drydock":  dict(pitch=0.55, wave="saw", band=(300, 2500), grit=3, tail=0.3, motif=m_dock, mg=0.9),
    "astronaut": dict(pitch=0.95, wave="sine", band=(1200, 7000), grit=0, tail=0.3, motif=m_suit, mg=0.8),
    "salvor":   dict(pitch=0.65, wave="saw", band=(300, 2500), grit=6, tail=0.2, motif=m_tug, mg=0.8),
    "shear":    dict(pitch=1.05, wave="fm", fmr=1.33, band=(4000, 10000), grit=0, tail=0.2, motif=m_torch, mg=0.8),
    "vesper":   dict(pitch=1.1, wave="tri", band=(1500, 6000), grit=0, tail=0.2, motif=m_sentry, mg=0.9),
    "wane":     dict(pitch=0.85, wave="tri", band=(600, 4000), grit=0, tail=0.45, motif=m_dusk, mg=0.9),
    "vigil":    dict(pitch=1.0, wave="fm", fmr=1.5, band=(2000, 8000), grit=0, tail=0.3, motif=m_crystal, mg=0.9),
    "hush":     dict(pitch=1.2, wave="square", band=(1500, 7000), grit=4, tail=0.1, motif=m_static, mg=0.9),
    "spall":    dict(pitch=0.95, wave="saw", band=(1000, 5000), grit=6, tail=0.15, motif=m_grit, mg=0.9),
    "tachyon":  dict(pitch=1.1, wave="square", band=(2000, 8000), grit=0, tail=0.2, motif=m_chrono, mg=0.85),
    "quasar":   dict(pitch=0.75, wave="fm", fmr=2.0, band=(800, 6000), grit=0, tail=0.4, motif=m_quasar, mg=0.9),
    "solstice": dict(pitch=1.05, wave="sine", band=(1500, 7000), grit=0, tail=0.4, motif=m_sunmoon, mg=0.85),
    "sable":    dict(pitch=1.05, wave="tri", band=(1200, 6000), grit=0, tail=0.2, motif=m_nightblade, mg=0.9),
    "ferrite":  dict(pitch=0.6, wave="fm", fmr=0.5, band=(400, 3000), grit=3, tail=0.25, motif=m_filings, mg=0.9),
    "redshift": dict(pitch=1.2, wave="saw", band=(2000, 8000), grit=0, tail=0.3, motif=m_doppler, mg=0.9),
    "crucible": dict(pitch=0.5, wave="saw", band=(250, 2000), grit=0, tail=0.3, motif=m_slag, mg=0.9),
    "comet":    dict(pitch=1.3, wave="tri", band=(3000, 10000), grit=0, tail=0.3, motif=m_comet, mg=0.9),
    "magnetar": dict(pitch=0.75, wave="fm", fmr=1.41, band=(400, 3000), grit=0, tail=0.35, motif=m_field, mg=0.9),
    "meridian": dict(pitch=1.05, wave="sine", band=(1500, 6000), grit=0, tail=0.3, motif=m_survey, mg=0.85),
    "capcom":   dict(pitch=1.15, wave="tri", band=(1500, 6000), grit=3, tail=0.25, motif=m_comms, mg=0.9),
    "accretor": dict(pitch=0.5, wave="fm", fmr=0.62, band=(300, 2500), grit=0, tail=0.35, motif=m_debris, mg=0.9),
    "rover":    dict(pitch=0.6, wave="square", band=(500, 3500), grit=4, tail=0.2, motif=m_rover, mg=0.9),
    "oort":     dict(pitch=0.7, wave="tri", band=(1800, 7000), grit=0, tail=0.45, motif=m_icebelt, mg=0.9),
    "gyre":     dict(pitch=0.8, wave="fm", fmr=0.5, band=(400, 3000), grit=0, tail=0.4, motif=m_storm, mg=0.9),
    "cinder":   dict(pitch=1.1, wave="saw", band=(1200, 6000), grit=4, tail=0.15, motif=m_burn, mg=0.9),
    "photon":   dict(pitch=1.3, wave="fm", fmr=2.0, band=(3000, 10000), grit=0, tail=0.3, motif=m_prism, mg=0.85),
    "albedo":   dict(pitch=0.6, wave="tri", band=(1500, 8000), grit=0, tail=0.35, motif=m_glare, mg=0.85),
    "mirage":   dict(pitch=1.05, wave="sine", band=(2500, 8000), grit=0, tail=0.45, motif=m_haze, mg=0.9),
    "ansible":  dict(pitch=1.15, wave="fm", fmr=1.5, band=(2000, 8000), grit=2, tail=0.25, motif=m_entangle, mg=0.9),
    "cadence":     dict(pitch=1.2, wave="tri", band=(2500, 9000), grit=0, tail=0.35, motif=m_carrier, mg=0.9),
    "summit":   dict(pitch=0.85, wave="tri", band=(900, 5000), grit=0, tail=0.35, motif=m_alpine, mg=0.8),
    "epoch":    dict(pitch=1.0, wave="fm", fmr=3.5, band=(2500, 9000), grit=0, tail=0.35, motif=m_clockwork, mg=0.85),
    "orrery":   dict(pitch=0.9, wave="fm", fmr=2.0, band=(1500, 6000), grit=0, tail=0.3, motif=m_orbits, mg=0.9),
    "strafe":   dict(pitch=1.0, wave="square", band=(1500, 7000), grit=3, tail=0.12, motif=m_smg, mg=0.8),
    "umbra":    dict(pitch=0.6, wave="fm", fmr=1.5, band=(300, 3500), grit=1, tail=0.4, motif=m_corona, mg=0.85),
    "kessler":  dict(pitch=1.0, wave="fm", fmr=2.7, band=(1200, 8000), grit=2, tail=0.25, motif=m_scrap, mg=0.85),
    "payload":  dict(pitch=1.1, wave="fm", fmr=2.4, band=(1800, 8000), grit=2, tail=0.25, motif=m_designator, mg=0.85),
    "drogue":   dict(pitch=0.7, wave="saw", band=(600, 4500), grit=4, tail=0.2, motif=m_reentry, mg=0.85),
    "stowaway": dict(pitch=1.25, wave="tri", band=(1500, 8000), grit=1, tail=0.18, motif=m_cargo, mg=0.8),
}


# ------------------------------------------------------------------ voicing

def V(P, f, dur=None):
    """A tone at frequency `f` (scalar or sweep) in the champion's timbre."""
    if np.isscalar(f):
        f = np.full(int(SR * dur), float(f))
    f = f * P["pitch"]
    w = P["wave"]
    if w == "fm":
        x = fm(f, P.get("fmr", 2.0), 1.8)
    elif w == "saw":
        x = lp2(osc(f, shape="saw") + osc(f * 1.006, shape="saw"), 3500) * 0.6
    elif w == "square":
        x = lp2(osc(f, shape="square", pw=0.35), 4000) * 0.7
    else:
        x = osc(f, shape=w)
    if P["grit"]:
        x = crush(x, P["grit"], 2)
    return x


def N(P, dur):
    lo, hi = P["band"]
    return bandpass(noise(dur), lo, hi)


def k_skillshot(P, d):
    n = int(SR * d)
    return mix(V(P, sweep(1600, 400, d)) * perc(n, decay=d * 0.35), N(P, d) * perc(n, decay=d * 0.15) * 0.5)


def k_dash(P, d):
    n = int(SR * d)
    whoosh = lp2(noise(d), sweep(600, 5000, d) * np.sin(np.linspace(0, np.pi, n)) + 300) * np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return mix(whoosh * 1.2, V(P, sweep(90, 240, d)) * env(n, 0.02, d * 0.5, 0.3, d * 0.3) * 0.45)


def k_area(P, d):
    n = int(SR * d)
    return mix(V(P, sweep(220, 660, d)) * env(n, d * 0.55, d * 0.3, 0.0, 0.05), V(P, 110, d) * env(n, 0.05, d * 0.7, 0.2, 0.1) * 0.3)


def k_empower(P, d):
    n = int(SR * d)
    return mix(V(P, sweep(300, 1500, d)) * env(n, 0.01, d * 0.7, 0.2, 0.1) * 0.6,
               at(V(P, 1500, 0.2) * perc(int(SR * 0.2), decay=0.06), d * 0.75))


def k_shield(P, d):
    n = int(SR * d)
    chord = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([330, 495, 660]))
    return chord * (1 + 0.25 * np.sin(phase(np.full(n, 11.0)))) * env(n, 0.02, d * 0.35, 0.35, d * 0.45) * 0.6


def k_heal(P, d):
    parts = [at(V(P, f, 0.45) * env(int(SR * 0.45), 0.02, 0.2, 0.3, 0.2) * 0.5, i * 0.07)
             for i, f in enumerate([523, 659, 784, 1047])]
    return mix(*parts, N(P, d) * env(int(SR * d), 0.2, 0.3, 0.2, 0.3) * 0.12)


def k_engage(P, d):
    n = int(SR * d)
    return mix(lp2(noise(d), sweep(400, 3000, d)) * env(n, 0.05, 0.2, 0.6, 0.15),
               drive(V(P, sweep(60, 160, d)), 2.5) * env(n, 0.02, 0.2, 0.6, 0.15) * 0.6)


def k_hook(P, d):
    ticks = mix(*[at(N(P, 0.02) * perc(int(SR * 0.02), decay=0.004) * (1 - k / 12), 0.03 + k * 0.035) for k in range(9)])
    return mix(V(P, sweep(900, 300, 0.25)) * perc(int(SR * 0.25), decay=0.1) * 0.5, ticks * 0.9)


def k_field(P, d):
    n = int(SR * d)
    wob = 1 + 0.6 * np.sin(phase(np.full(n, 6.0)))
    drone = lp2(V(P, 82, d) + V(P, 82.6, d), 400 + 500 * wob) * env(n, 0.1, 0.3, 0.5, 0.3)
    return mix(drone * 0.6, V(P, sweep(160, 320, d)) * env(n, 0.2, 0.3, 0.3, 0.3) * 0.35)


def k_haste(P, d):
    n = int(SR * d)
    arp = mix(*[at(V(P, f, 0.08) * perc(int(SR * 0.08), decay=0.03), i * 0.05) for i, f in enumerate([660, 880, 1100, 1320, 1760])])
    return mix(V(P, sweep(400, 1600, d)) * env(n, 0.01, 0.3, 0.3, 0.1) * 0.5, arp * 0.45)


def k_repulse(P, d):
    n = int(SR * d)
    thump = drive(osc(sweep(140 * P["pitch"], 38, d), shape="sine"), 2) * perc(n, decay=0.18)
    return mix(thump, lp2(noise(d), sweep(5000, 300, d)) * perc(n, decay=0.12) * 0.8, V(P, 220, d) * perc(n, decay=0.2) * 0.3)


def k_blink(P, d):
    out = V(P, sweep(2400, 200, 0.12)) * perc(int(SR * 0.12), decay=0.05)
    inn = V(P, sweep(200, 2400, 0.14)) * env(int(SR * 0.14), 0.1, 0.02, 0.0, 0.02)
    return mix(crush(mix(out, at(inn, 0.12)), 5, 3) * 0.7, at(N(P, 0.08) * perc(int(SR * 0.08), decay=0.02) * 0.4, 0.24))


def k_guard(P, d):
    """Taking the team's hits (Last Line): a braced low chord with a hull
    clang on top that rings out."""
    n = int(SR * d)
    chord = sum(V(P, f, d) * (0.75 ** i) for i, f in enumerate([110, 165, 220]))
    clang = fm(sweep(520, 480, d), 2.76, 3 * perc(n, decay=0.05)) * perc(n, decay=0.25) * 0.4
    return mix(chord * env(n, 0.03, d * 0.4, 0.5, d * 0.4) * 0.55, clang)


def k_cone(P, d):
    """A fan of energy thrown forward (Static Fan): a sharp crack that splits
    into three detuned zaps fanning out left to right, over a hiss burst."""
    n = int(SR * d)
    crack = lp2(noise(d), sweep(9000, 1200, d)) * perc(n, decay=0.05)
    zaps = mix(*[at(V(P, sweep(1800 + 300 * k, 500 + 150 * k, 0.16)) * perc(int(SR * 0.16), decay=0.05) * 0.5, 0.02 + 0.035 * k)
                 for k in range(3)])
    body = V(P, sweep(500, 180, d)) * perc(n, decay=d * 0.4) * 0.35
    return mix(crack * 0.8, zaps, body)


def k_wave(P, d):
    """A slow wall of static rolling out (Ion Storm): a low surge that swells
    and passes, a crackling noise bed that grows with it, and a deep rumble."""
    n = int(SR * d)
    swell = np.sin(np.linspace(0, np.pi, n)) ** 0.8
    rumble = lp2(V(P, 55, d) + V(P, 55.7, d), 300) * swell * 0.6
    bed = bandpass(noise(d), 1200, 6000) * swell * 0.45
    rng_w = np.random.default_rng(7)
    pops = mix(*[at(N(P, 0.03) * perc(int(SR * 0.03), decay=0.006) * 0.8, float(t))
                 for t in np.sort(rng_w.uniform(0.05, d - 0.1, 18))])
    surge = V(P, sweep(90, 260, d)) * env(n, d * 0.3, d * 0.3, 0.3, d * 0.3) * 0.35
    return mix(rumble, bed, pops * swell[: len(pops)] if len(pops) <= n else pops, surge)


def k_spin(P, d):
    """A spin that hits all around (Coil's Magnet Spin): a whirling whoosh
    that pans in and out of focus twice, with a rising hum under it."""
    n = int(SR * d)
    whirl = 0.5 + 0.5 * np.sin(phase(np.full(n, 2.0 / d)) - np.pi / 2)
    whoosh = lp2(noise(d), 500 + 3500 * whirl) * whirl * np.sin(np.linspace(0, np.pi, n)) ** 0.7
    hum = V(P, sweep(110, 330, d)) * env(n, 0.03, d * 0.6, 0.3, d * 0.3) * 0.35
    return mix(whoosh * 1.1, hum)


def k_slam(P, d):
    """A two-fisted ground slam (Coil's Polar Slam): a short rising wind-up,
    then a heavy low impact with a crack and a charged ring-out."""
    up = V(P, sweep(200, 700, 0.22)) * env(int(SR * 0.22), 0.18, 0.02, 0.0, 0.02) * 0.4
    m = int(SR * (d - 0.2))
    boom = drive(osc(sweep(90 * P["pitch"], 32, d - 0.2), shape="sine"), 3) * perc(m, decay=0.2)
    crack = lp2(noise(0.15), 6000) * perc(int(SR * 0.15), decay=0.025)
    ring = fm(np.full(m, 180.0 * P["pitch"]), 1.5, 2.0) * perc(m, decay=0.3) * 0.25
    return mix(up, at(mix(boom, crack * 0.8, ring), 0.22))


def k_gravwell(P, d):
    """A gravity well stamped into the floor (Monolith's Grav Well): a short
    low suck-in, then a heavy sub thump with a warped, pitch-bending ring
    that drags downward as the enemies are pulled in."""
    pre = int(SR * 0.12)
    suck = lp2(noise(0.12), sweep(3000, 300, 0.12)) * np.linspace(0, 1, pre) ** 2 * 0.5
    m = int(SR * (d - 0.12))
    thump = drive(osc(sweep(70 * P["pitch"] * 2, 28, d - 0.12), shape="sine"), 2.5) * perc(m, decay=0.22)
    warp = fm(sweep(260, 90, d - 0.12), 1.41, 3.0) * perc(m, decay=0.3) * 0.3
    return mix(suck, at(mix(thump, warp), 0.12))


def k_gravhook(P, d):
    """Space folding in (Monolith's Gravity Hook): a reversed whoosh that
    rushes in from all sides, a rising bent tone, and a dull heavy clunk as
    everything arrives at once."""
    n = int(SR * d)
    rush_d = d * 0.7
    rn = int(SR * rush_d)
    rush = lp2(noise(rush_d), sweep(400, 4500, rush_d)) * np.linspace(0, 1, rn) ** 2.5
    bend = V(P, sweep(90, 420, rush_d)) * np.linspace(0, 1, rn) ** 2 * 0.35
    cd = d - rush_d
    cn = int(SR * cd)
    clunk = drive(osc(sweep(120, 45, cd), shape="sine"), 3) * perc(cn, decay=0.12)
    knock = lp2(noise(cd), 1200) * perc(cn, decay=0.03) * 0.6
    return mix(mix(rush, bend), at(mix(clunk, knock), rush_d))



def k_hookthrow(P, d):
    """Monolith's reworked Gravity Hook being thrown: a heavy clank as the
    grav-anchor fires, a chain paying out fast behind it, and a low warped
    whistle as it flies down the line."""
    n = int(SR * d)
    clank = mix(fm(sweep(240, 200, 0.25), 2.76, 4 * perc(int(SR * 0.25), decay=0.03)) * perc(int(SR * 0.25), decay=0.07) * 0.6,
                drive(osc(sweep(150, 60, 0.18), shape="sine"), 2.5) * perc(int(SR * 0.18), decay=0.05) * 0.7)
    chain = mix(*[at(bandpass(noise(0.025), 1800, 6500) * perc(int(SR * 0.025), decay=0.005) * (1 - k / 14), 0.04 + k * 0.026 * (1 + k * 0.04))
                  for k in range(12)])
    whistle = V(P, sweep(700, 240, d)) * env(n, 0.02, d * 0.5, 0.2, d * 0.3) * 0.3
    return mix(clank, chain * 0.7, whistle)


def k_longhaul_lock(P, d):
    """Beepis's reworked Long Haul: a targeting computer beeps three times as
    it locks on (the courier's three-note approach beep), then the railgun
    capacitor dumps into a homing slug with a heavy crack and a rising seeker
    whine that chases off after the target."""
    n = int(SR * d)
    beeps = mix(*[at(osc(np.full(int(SR * 0.05), f), shape="square", pw=0.4) * perc(int(SR * 0.05), decay=0.03) * 0.35, t)
                  for f, t in [(1760, 0.0), (2093, 0.07), (2637, 0.14)]])
    lock = osc(np.full(int(SR * 0.08), 3520), shape="sine") * env(int(SR * 0.08), 0.005, 0.05, 0.6, 0.02) * 0.25
    crack = mix(drive(osc(sweep(220, 60, 0.22), shape="sine"), 3) * perc(int(SR * 0.22), decay=0.06),
                highpass(noise(0.05), 2500) * perc(int(SR * 0.05), decay=0.008) * 0.8)
    rem = max(d - 0.3, 0.2)
    seeker = lp2(osc(sweep(900, 2600, rem), shape="saw"), 4000) * env(int(SR * rem), 0.02, rem * 0.5, 0.4, rem * 0.4) * 0.22
    return mix(beeps, at(lock, 0.2), at(crack, 0.28), at(seeker, 0.3))


def k_singularity(P, d):
    """A singularity charging then collapsing (Monolith's ultimate): a deep
    swirling drone that tightens and rises for the one-second charge, with
    a phasing whirl, then a crushing implosion and sub drop."""
    ch = 1.0
    cn = int(SR * ch)
    swirl = 0.5 + 0.5 * np.sin(phase(sweep(2.0, 9.0, ch)))
    drone = V(P, sweep(45, 180, ch)) * np.linspace(0.2, 1, cn) ** 1.5 * 0.45
    whirl = lp2(noise(ch), 300 + 2500 * swirl) * swirl * np.linspace(0, 1, cn) ** 2 * 0.5
    rest = max(d - ch, 0.4)
    m = int(SR * rest)
    crush_ = drive(osc(sweep(140, 22, rest), shape="sine"), 4) * perc(m, decay=0.35)
    crack = lp2(noise(0.2), 5000) * perc(int(SR * 0.2), decay=0.03) * 0.7
    return mix(mix(drone, whirl), at(mix(crush_, crack), ch))


# ---- Comet
def k_iceshard(P, d):  # a hard crystal crack that whistles away
    n = int(SR * d)
    crack = bandpass(noise(0.06), 3000, 11000) * perc(int(SR * 0.06), decay=0.01) * 1.2
    whistle = V(P, sweep(2400, 900, d)) * perc(n, decay=d * 0.4) * 0.5
    return mix(crack, whistle, at(N(P, d * 0.6) * perc(int(SR * d * 0.6), decay=0.05) * 0.4, 0.03))


def k_frostshell(P, d):  # ice creaking over the body, a cold ringing glass chord
    n = int(SR * d)
    creak = mix(*[at(bandpass(noise(0.04), 1500, 5000) * perc(int(SR * 0.04), decay=0.015) * (0.6 - k * 0.05), k * 0.05) for k in range(8)])
    chord = sum(V(P, f, d) * (0.6 ** i) for i, f in enumerate([660, 990, 1320])) * env(n, 0.05, d * 0.3, 0.3, d * 0.4) * 0.35
    return mix(creak, chord)


def k_tailspin(P, d):  # a fast circular whoosh with ice spray
    n = int(SR * d)
    swirl = 0.5 + 0.5 * np.sin(phase(np.full(n, 7.0)))
    whoosh = lp2(noise(d), 800 + 4000 * swirl) * np.sin(np.linspace(0, np.pi, n)) * 0.9
    spray = bandpass(noise(d), 5000, 11000) * env(n, 0.1, 0.2, 0.2, 0.1) * 0.3
    return mix(whoosh, spray, V(P, sweep(300, 600, d)) * perc(n, decay=0.2) * 0.25)


def k_longburn(P, d):  # a roaring launch that trails off into a freezing hiss
    n = int(SR * d)
    roar = lp2(noise(d), sweep(600, 6000, d)) * env(n, 0.05, d * 0.4, 0.6, d * 0.4) * 0.9
    thrust = drive(V(P, sweep(70, 180, d)), 2.5) * env(n, 0.02, d * 0.5, 0.5, d * 0.3) * 0.5
    freeze = at(bandpass(noise(0.5), 4000, 10000) * env(int(SR * 0.5), 0.05, 0.1, 0.4, 0.3) * 0.35, d * 0.6)
    return mix(roar, thrust, freeze)


# ---- Magnetar
def k_fieldline(P, d):  # a bolt that snaps down a humming line
    n = int(SR * d)
    snap = fm(sweep(1800, 400, d), 1.41, 4 * perc(n, decay=0.05)) * perc(n, decay=d * 0.4) * 0.6
    line = lp2(osc(np.full(n, 110.0), shape="saw"), 700) * env(n, 0.01, d, 0.4, 0.1) * 0.25
    return mix(snap, line)


def k_magrepulse(P, d):  # a magnetic shove: low boom with a ringing field flare
    n = int(SR * d)
    boom = drive(osc(sweep(120, 40, d), shape="sine"), 2.2) * perc(n, decay=0.2)
    flare = fm(sweep(400, 900, d), 2.0, 2.5) * perc(n, decay=0.25) * 0.35
    return mix(boom, flare, lp2(noise(d), sweep(4000, 300, d)) * perc(n, decay=0.1) * 0.5)


def k_attract(P, d):  # a rising suck-in that clicks shut
    n = int(SR * d)
    suck = lp2(noise(d), sweep(300, 4000, d)) * np.linspace(0, 1, n) ** 2 * 0.7
    rise = V(P, sweep(150, 600, d)) * np.linspace(0, 1, n) * 0.35
    click = at(osc(1800, 0.04, shape="square") * perc(int(SR * 0.04), decay=0.01) * 0.4, d * 0.9)
    return mix(suck, rise, click)


def k_neutroncore(P, d):  # a deep gathering pull that swells and detonates
    ch = d * 0.7
    cn = int(SR * ch)
    gather = lp2(osc(sweep(40, 90, ch), shape="saw") + osc(sweep(41, 92, ch), shape="saw"), 500) * np.linspace(0, 1, cn) ** 1.5 * 0.5
    hiss = lp2(noise(ch), sweep(200, 3000, ch)) * np.linspace(0, 1, cn) ** 2 * 0.4
    rest = max(d - ch, 0.5)
    m = int(SR * rest)
    blast = drive(osc(sweep(160, 25, rest), shape="sine"), 4) * perc(m, decay=0.4)
    crack = lp2(noise(0.25), 6000) * perc(int(SR * 0.25), decay=0.04) * 0.8
    return mix(mix(gather, hiss), at(mix(blast, crack), ch))


# ---- Meridian
def k_drawroute(P, d):  # a pen line drawn fast, ending in a confirm chime
    n = int(SR * d)
    pen = bandpass(noise(d), 2500, 6500) * (0.5 + 0.5 * np.sin(phase(np.full(n, 30.0)))) * env(n, 0.01, d * 0.6, 0.3, 0.05) * 0.5
    chime = at(V(P, 1046, 0.25) * perc(int(SR * 0.25), decay=0.08) * 0.4, d * 0.7)
    return mix(pen, chime)


def k_waypoint(P, d):  # a stake hammered in and a sonar ping
    knock = lp2(noise(0.05), 1500) * perc(int(SR * 0.05), decay=0.015) * 1.1
    ping = at(V(P, 1568, 0.4) * perc(int(SR * 0.4), decay=0.15) * 0.4, 0.05)
    return mix(knock, ping, at(V(P, 784, 0.3) * perc(int(SR * 0.3), decay=0.1) * 0.25, 0.12))


def k_fence(P, d):  # posts driven in a row and a taut wire twang
    posts = mix(*[at(lp2(noise(0.04), 1200) * perc(int(SR * 0.04), decay=0.012) * 0.8, k * 0.07) for k in range(4)])
    n = int(SR * d)
    twang = fm(np.full(n, 196.0), 3.0, 2.0 * perc(n, decay=0.1)) * perc(n, decay=d * 0.5) * 0.35
    return mix(posts, at(twang, 0.25))


def k_primemeridian(P, d):  # a long bright line drawn across the sky, a choral swell
    n = int(SR * d)
    line = V(P, sweep(400, 1600, d)) * env(n, 0.05, d * 0.5, 0.4, d * 0.3) * 0.35
    choir = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([523, 659, 784, 1046])) * env(n, d * 0.3, d * 0.3, 0.4, d * 0.3) * 0.3
    sweepn = bandpass(noise(d), 2000, 8000) * np.sin(np.linspace(0, np.pi, n)) * 0.2
    return mix(line, choir, sweepn)
def k_drop(P, d):
    """A supply drop called from orbit (Capcom's crates): a radio call-in
    click, a falling whistle, then a heavy crate thud and a latch."""
    click = bandpass(noise(0.03), 2000, 6000) * perc(int(SR * 0.03), decay=0.008)
    fall_d = d * 0.55
    wv = V(P, sweep(2200, 500, fall_d))
    whistle = wv * env(len(wv), 0.05, fall_d * 0.6, 0.3, fall_d * 0.2) * 0.35
    rest = d - fall_d
    thud = drive(osc(sweep(120, 45, rest), shape="sine"), 2.5) * perc(int(SR * rest), decay=0.12)
    latch = fm(np.full(int(SR * 0.08), 900.0), 2.0, 2.0) * perc(int(SR * 0.08), decay=0.02) * 0.3
    return mix(click * 0.6, at(whistle, 0.03), at(mix(thud, at(latch, 0.06)), fall_d))


def k_sonar(P, d):
    """A tracking sweep (Ground Track): a clean ping that rings out, an echo
    coming back quieter, and a soft scanning swish."""
    n = int(SR * d)
    pv = V(P, 1320, d)
    ping = pv * perc(len(pv), decay=d * 0.35) * 0.5
    ev = V(P, 1320, d * 0.6)
    echo = at(ev * perc(len(ev), decay=d * 0.2) * 0.25, d * 0.35)
    swish = bandpass(noise(d), 800, 3000) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.2
    return mix(ping, echo, swish)


def k_fortify(P, d):
    """Hardening plates (Dense): plates slamming shut one after another over a
    low braced hum."""
    n = int(SR * d)
    hv = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([98, 147]))
    hum = hv * env(len(hv), 0.02, d * 0.4, 0.5, d * 0.4) * 0.4
    slams = mix(*[at(drive(osc(sweep(260 - 40 * k, 90, 0.12), shape="sine"), 2.0) * perc(int(SR * 0.12), decay=0.03) * 0.6, 0.05 * k) for k in range(4)])
    return mix(hum, slams)


def k_ram(P, d):
    """A charge that bowls through (Ram, Roll): engines surging, a rumble,
    and a crunching impact two-thirds in."""
    n = int(SR * d)
    surge = lp2(noise(d), sweep(300, 2500, d)) * env(n, 0.05, d * 0.5, 0.5, d * 0.2) * 0.6
    rv = drive(V(P, sweep(55, 110, d)), 2.0)
    rumble = rv * env(len(rv), 0.02, d * 0.5, 0.5, d * 0.2) * 0.5
    crunch = lp2(noise(0.12), 3500) * perc(int(SR * 0.12), decay=0.03)
    return mix(surge, rumble, at(crunch, d * 0.6))


def k_anchor(P, d):
    """A drill boring in and locking (Drill Anchor): a whine spinning up and
    down in pitch, grinding rock, then a heavy clamp."""
    n = int(SR * d)
    wv = V(P, sweep(300, 900, d * 0.6))
    whine = wv * env(len(wv), 0.05, d * 0.3, 0.6, d * 0.2) * 0.35
    grind = lp2(noise(d), 1400) * (0.6 + 0.4 * np.sin(phase(np.full(n, 30.0)))) * env(n, 0.1, d * 0.4, 0.5, d * 0.3) * 0.5
    clamp = drive(osc(sweep(150, 40, 0.3), shape="sine"), 3) * perc(int(SR * 0.3), decay=0.1)
    return mix(whine, grind, at(clamp, d * 0.45))


def k_gather(P, d):
    """Debris rushing in (Gather): a reversed whoosh from all around, metal
    pieces clacking together as they land."""
    n = int(SR * d)
    rush = lp2(noise(d), sweep(500, 4000, d)) * np.linspace(0, 1, n) ** 2 * 0.7
    rng_g = np.random.default_rng(5)
    clacks = mix(*[at(fm(np.full(int(SR * 0.06), float(f)), 2.4, 2.5) * perc(int(SR * 0.06), decay=0.015) * 0.4, float(t))
                   for f, t in zip(rng_g.uniform(400, 900, 5), np.sort(rng_g.uniform(d * 0.55, d * 0.95, 5)))])
    return mix(rush, clacks)


def p_crate_open(P):  # Capcom: a crate popping open, a pickup chime
    d = 0.35
    pop = bandpass(noise(0.05), 800, 4000) * perc(int(SR * 0.05), decay=0.015)
    tones = [(V(P, f, 0.18), t) for f, t in [(880, 0.03), (1320, 0.09)]]
    chime = mix(*[at(v * perc(len(v), decay=0.06) * 0.35, t) for v, t in tones])
    return space(mix(pop * 0.8, chime), P["tail"] * 0.6)


def p_debris_lock(P):  # Accretor: a plate clamping on as shielding
    d = 0.3
    clank = fm(np.full(int(SR * d), 420.0), 2.31, 3 * perc(int(SR * d), decay=0.03)) * perc(int(SR * d), decay=0.08) * 0.5
    hv = V(P, 196, d)
    hum = hv * env(len(hv), 0.02, 0.1, 0.4, 0.15) * 0.3
    return space(mix(clank, hum), P["tail"] * 0.5)


def p_debris_drop(P):  # Accretor: debris knocked loose and clattering down
    return space(m_debris(P, 0.6)[: int(SR * 0.3)] * 0.6, P["tail"] * 0.4)
def k_jump(P, d):
    """A long thruster jump (Parsec's ultimate): a rising launch roar, a
    falling whistle while airborne, then the crash landing."""
    up = 0.35
    un = int(SR * up)
    launch = mix(lp2(noise(up), sweep(300, 3000, up)) * np.linspace(0.3, 1, un), drive(osc(sweep(60, 140, up), shape="sine"), 2) * 0.5) * perc(un, decay=0.3)
    fall = max(d - up - 0.3, 0.2)
    whistle = V(P, sweep(1800, 500, fall)) * env(int(SR * fall), 0.05, 0.2, 0.5, 0.1) * 0.15
    m = int(SR * 0.4)
    crash = mix(drive(osc(sweep(120, 30, 0.4), shape="sine"), 4) * perc(m, decay=0.15), lp2(noise(0.4), 3000) * perc(m, decay=0.05) * 0.7)
    return mix(launch, at(whistle, up), at(crash, up + fall))
def k_nightfall(P, d):  # Sable, Dead of Night: the light drops out, then every mark cuts at once
    n = int(SR * d)
    drop = lp2(noise(d), sweep(5000, 200, d)) * env(n, 0.01, 0.2, 0.3, 0.3) * 0.5
    cuts = mix(*[at(highpass(noise(0.05), 3000) * perc(int(SR * 0.05), decay=0.012) * 0.7, d * 0.45 + k * 0.035) for k in range(5)])
    return mix(drop, cuts)


def k_slam_magnet(P, d):  # Ferrite, Slam: a magnetic suck-in that ends in a heavy clang
    n = int(SR * d)
    suck = osc(sweep(60, 220, d * 0.6), shape="saw") * env(int(SR * d * 0.6), 0.2, 0.1, 0.8, 0.05) * 0.35
    clang = fm(np.full(int(SR * 0.5), 180.0 * P["pitch"]), 2.76, 2.2) * perc(int(SR * 0.5), decay=0.15) * 0.6
    thud = lp2(noise(0.15), 400) * perc(int(SR * 0.15), decay=0.05) * 1.2
    return mix(lp2(suck, 1500), at(clang, d * 0.6), at(thud, d * 0.6))


def k_light_delay(P, d):  # Redshift, Light Delay: a ticking ring that winds down, then a bright crack
    n = int(SR * d)
    ticks = mix(*[at(osc(np.full(int(SR * 0.03), 2600.0 - k * 180), shape="sine") * perc(int(SR * 0.03), decay=0.01) * 0.3, k * d / 9) for k in range(8)])
    crack = mix(highpass(noise(0.12), 2500) * perc(int(SR * 0.12), decay=0.03), osc(sweep(3000, 400, 0.25), shape="sine") * perc(int(SR * 0.25), decay=0.08) * 0.4)
    return mix(ticks, at(crack, d * 0.85))


def k_lend(P, d):
    """Oort's Lend Belt: shards whirl off and glide to an ally, chiming."""
    n = int(SR * d)
    whirl = bandpass(noise(d), sweep(800, 3000, d), sweep(2000, 6000, d)) * env(n, 0.05, 0.2, 0.4, 0.2) * 0.5
    glide = V(P, sweep(500, 1100, d)) * env(n, 0.05, d * 0.5, 0.3, 0.2) * 0.35
    return mix(whirl, glide)


def k_heliopause(P, d):
    """Oort's Heliopause: a vast glacial swell as eight shards fan out."""
    n = int(SR * d)
    swell = mix(V(P, sweep(80, 160, d)), V(P, sweep(120, 240, d)) * 0.6) * env(n, 0.3, 0.3, 0.5, 0.3) * 0.5
    fan = mix(*[at(fm(1500 + 150 * k, 3.5, 1.0, 0.25) * perc(int(SR * 0.25), decay=0.08), 0.05 + k * 0.06) for k in range(8)])
    return mix(swell, fan * 0.3)


def k_storm(P, d):
    """Gyre's storms: wind that winds up into a spinning roar."""
    n = int(SR * d)
    spin = 1 + 0.7 * np.sin(phase(sweep(3.0, 9.0, d)))
    wind = bandpass(noise(d), 400 * spin, 2500 * spin) * env(n, 0.1, d * 0.5, 0.5, d * 0.3)
    return mix(wind * 0.8, V(P, sweep(90, 180, d)) * env(n, 0.1, 0.3, 0.4, 0.2) * 0.3)


def k_flashover(P, d):
    """Cinder's Flashover: a sucked-in breath of air, then everything lights."""
    n = int(SR * d)
    inhale = lp2(noise(0.18), sweep(400, 3000, 0.18)) * env(int(SR * 0.18), 0.16, 0.01, 0.0, 0.01) * 0.5
    whump = drive(osc(sweep(120, 40, d), shape="sine"), 2.5) * perc(n, decay=0.15)
    roar = lp2(noise(d), sweep(5000, 800, d)) * env(n, 0.01, 0.1, 0.5, d * 0.4) * 0.6
    return mix(inhale, at(mix(whump, roar), 0.16))


def k_burnout(P, d):
    """Cinder's Burnout: a screaming streak with three impacts along it."""
    n = int(SR * d)
    streak = mix(lp2(noise(d), sweep(1000, 8000, d)) * env(n, 0.02, d * 0.6, 0.3, 0.1) * 0.7,
                 V(P, sweep(200, 1200, d)) * env(n, 0.02, d * 0.6, 0.3, 0.1) * 0.35)
    hits = mix(*[at(drive(osc(sweep(180, 60, 0.12), shape="sine"), 2) * perc(int(SR * 0.12), decay=0.04), t) for t in (0.15, 0.28, 0.41)])
    return mix(streak, hits * 0.7)


def k_redspot(P, d):
    """Gyre's Great Red Spot: a huge slow vortex with thunder pulsing in it."""
    n = int(SR * d)
    spin = 1 + 0.5 * np.sin(phase(np.full(n, 2.2)))
    vortex = bandpass(noise(d), 150 * spin, 1200 * spin) * env(n, 0.2, d * 0.5, 0.6, d * 0.3)
    pulses = mix(*[at(drive(lp2(noise(0.3), 300) * 3.0, 1.6) * perc(int(SR * 0.3), decay=0.1), t) for t in (0.1, 0.45, 0.8)])
    return mix(vortex * 0.8, pulses * 0.5, V(P, sweep(55, 80, d)) * env(n, 0.2, 0.4, 0.5, 0.3) * 0.3)


def k_delayed(P, d):
    """A marked shot that lands later (Lead Shot): a click, a rising whine, a crack."""
    n = int(SR * d)
    click = bandpass(noise(0.02), 2000, 6000) * perc(int(SR * 0.02), decay=0.005)
    whine = V(P, sweep(600, 1800, d)) * np.linspace(0, 1, n) ** 2 * 0.35
    crack = lp2(noise(0.15), 6000) * perc(int(SR * 0.15), decay=0.03) * 0.8
    return mix(click, whine, at(crack, d * 0.85))


def k_beam(P, d):
    """A straight energy beam (Pulse): a charge-up then a bright sustained zap."""
    n = int(SR * d)
    charge = V(P, sweep(200, 900, d * 0.4)) * np.linspace(0, 1, int(SR * d * 0.4)) * 0.3
    zap = mix(fm(np.full(n, 880.0 * P["pitch"]), 1.5, 2.0), bandpass(noise(d), 3000, 9000) * 0.4) * perc(n, decay=d * 0.4) * 0.6
    return mix(charge, at(zap, d * 0.35))


def k_lens(P, d):
    """A gravity lens forming (Lensing): a glassy bend in pitch that settles."""
    n = int(SR * d)
    bend = V(P, sweep(900, 600, d)) * env(n, 0.05, d * 0.3, 0.5, d * 0.4) * 0.4
    ring = fm(np.full(n, 1500.0), 1.41, 1.2) * perc(n, decay=d * 0.35) * 0.25
    return mix(bend, ring)


def k_channel_beam(P, d):
    """A long channelled beam (the Quasar ult): a roaring held tone that swells."""
    n = int(SR * d)
    roar = lp2(mix(V(P, np.full(n, 110.0)), V(P, np.full(n, 165.0)) * 0.6), sweep(800, 4000, d)) * env(n, 0.1, d * 0.3, 0.8, d * 0.3) * 0.6
    hiss = bandpass(noise(d), 2000, 8000) * env(n, 0.15, d * 0.3, 0.6, d * 0.3) * 0.3
    return mix(roar, hiss)


def k_replay(P, d):
    """Time folding back (Causality Loop): a reversed swell that snaps forward."""
    n = int(SR * d)
    rev = V(P, sweep(300, 1400, d)) * np.linspace(0, 1, n) ** 3 * 0.5
    snap = bandpass(noise(0.08), 1500, 7000) * perc(int(SR * 0.08), decay=0.02) * 0.8
    return mix(rev, at(snap, d * 0.95))


def k_dual(P, d):
    """Day and Night together (the Solstice ult): a major and a minor chord stacked."""
    n = int(SR * d)
    hi = sum(V(P, f, d) * 0.3 for f in [523, 659, 784])
    lo = sum(V(P, f, d) * 0.3 for f in [220, 262, 330])
    return mix(hi * env(n, 0.05, d * 0.3, 0.6, d * 0.4), at(lo * env(n, 0.1, d * 0.3, 0.6, d * 0.4), 0.08)) * 0.6


def k_swap(P, d):
    """Trading places (Ansible's Swap): a tone that splits in two and the
    halves cross over, one rising, one falling, with a click at the crossing."""
    n = int(SR * d)
    up = V(P, sweep(300, 1200, d)) * env(n, 0.01, d * 0.5, 0.3, d * 0.3) * 0.4
    down = V(P, sweep(1200, 300, d)) * env(n, 0.01, d * 0.5, 0.3, d * 0.3) * 0.4
    click = at(N(P, 0.03) * perc(int(SR * 0.03), decay=0.006), d * 0.5)
    return mix(up, down, click)


def k_entangle(P, d):
    """Two lives tied together (Quantum Pair): two detuned drones that beat
    against each other and slowly lock into one, under paired chimes."""
    n = int(SR * d)
    a = V(P, np.full(n, 220.0))
    b = V(P, sweep(212, 220, d))
    lock = env(n, 0.1, d * 0.4, 0.6, d * 0.4)
    chimes = mix(*[at(fm(np.full(int(SR * 0.3), f), 2.0, 1.0) * perc(int(SR * 0.3), decay=0.08), t)
                   for f, t in [(880, 0.05), (880, 0.35), (1320, 0.6)]]) * 0.3
    return mix((a + b) * lock * 0.35, chimes)


def k_bounce(P, d):
    """A signal bouncing (Carrier): three quick pinging hops, each a little
    higher, with a carrier whoosh between them."""
    hops = mix(*[at(V(P, sweep(700 + 250 * k, 1400 + 250 * k, 0.1)) * perc(int(SR * 0.1), decay=0.035) * 0.55, k * 0.11)
                 for k in range(3)])
    n = int(SR * d)
    whoosh = lp2(noise(d), 2500) * np.sin(np.linspace(0, np.pi, n)) * 0.25
    return mix(hops, whoosh)


def k_broadcast(P, d):
    """Going on the air (Broadcast): a rising carrier sweep that opens into
    a wide shimmering chord, with a radio squelch at the start."""
    n = int(SR * d)
    squelch = crush(bandpass(noise(0.12), 1500, 6000), 5, 3) * perc(int(SR * 0.12), decay=0.04) * 0.5
    sweep_up = V(P, sweep(200, 900, d * 0.5)) * env(int(SR * d * 0.5), 0.02, d * 0.3, 0.6, 0.05) * 0.35
    chord = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([440, 554, 659, 880])) \
        * (1 + 0.2 * np.sin(phase(np.full(n, 6.0)))) * env(n, d * 0.35, d * 0.3, 0.4, d * 0.3) * 0.3
    return mix(squelch, sweep_up, chord)


def k_align(P, d):
    """Planets lining up and firing (Align): ratchet clicks as they line up,
    then a volley of three bright launches."""
    clicks = mix(*[at(bandpass(noise(0.015), 2500, 7000) * perc(int(SR * 0.015), decay=0.003), k * 0.03) for k in range(5)])
    shots = mix(*[at(V(P, sweep(1800, 600, 0.15)) * perc(int(SR * 0.15), decay=0.05) * 0.5, 0.17 + k * 0.05) for k in range(3)])
    return mix(clicks * 0.8, shots)


def k_orbit_spin(P, d):
    """Planets whirling up (Spin): a winding clockwork ratchet that speeds up
    into a whirring hum."""
    n = int(SR * d)
    times = np.cumsum(np.linspace(0.06, 0.015, 18))
    ratchet = mix(*[at(bandpass(noise(0.012), 2500, 7000) * perc(int(SR * 0.012), decay=0.003), float(t)) for t in times if t < d])
    whirr = V(P, sweep(150, 600, d)) * (0.6 + 0.4 * np.sin(phase(sweep(4.0, 30.0, d)))) * env(n, 0.05, d * 0.6, 0.4, d * 0.3) * 0.3
    return mix(ratchet * 0.7, whirr)


def k_orrery(P, d):
    """The whole system unfolding (Grand Orrery): a deep brass bell, then
    gears turning and a rising chord as planets spread out."""
    n = int(SR * d)
    bell = fm(np.full(n, 165.0), 1.4, 4.0 * perc(n, decay=0.2)) * perc(n, decay=0.5) * 0.45
    gears = mix(*[at(bandpass(noise(0.02), 2000, 6000) * perc(int(SR * 0.02), decay=0.004), 0.1 + k * 0.06) for k in range(10)]) * 0.5
    rise = sum(V(P, sweep(f, f * 1.5, d), None) * 0.25 for f in (220, 330))
    return mix(bell, gears, rise * env(n, d * 0.3, d * 0.3, 0.3, d * 0.3))


def k_mirror(P, d):
    """A mirror set down (Place Mirror): a glass pane chime that rings out
    over a short rising shimmer."""
    n = int(SR * d)
    pane = fm(np.full(n, 1568.0), 3.0, 1.2 * perc(n, decay=0.05)) * perc(n, decay=d * 0.4) * 0.45
    rise = V(P, sweep(600, 1400, d)) * env(n, 0.02, d * 0.5, 0.1, d * 0.3) * 0.25
    tick = lp2(noise(0.03), 4000) * perc(int(SR * 0.03), decay=0.008) * 0.6
    return mix(tick, pane, rise)


def k_mirror_step(P, d):
    """A blink into a mirror (Lightstep): light folds in with a downward glass
    sweep and pops out with a bright ping."""
    folds = V(P, sweep(2600, 500, 0.14)) * perc(int(SR * 0.14), decay=0.05) * 0.5
    ping = fm(np.full(int(SR * 0.25), 2093.0), 2.0, 0.8) * perc(int(SR * 0.25), decay=0.07) * 0.4
    return mix(folds, at(ping, 0.13), at(highpass(noise(0.1), 5000) * perc(int(SR * 0.1), decay=0.03) * 0.3, 0.13))


def k_laser(P, d):
    """A charged laser (Laser): a rising capacitor whine for the charge, then
    a wide blast with a sizzling beam tail."""
    ch = 0.75
    nc = int(SR * ch)
    whine = V(P, sweep(300, 2400, ch)) * env(nc, ch * 0.9, 0.02, 0.0, 0.02) * 0.4
    blast_d = max(d - ch, 0.4)
    nb = int(SR * blast_d)
    blast = drive(osc(sweep(220, 60, blast_d), shape="saw"), 2.5) * perc(nb, decay=0.25) * 0.6
    sizzle = bandpass(noise(blast_d), 2000, 9000) * env(nb, 0.005, 0.1, 0.4, blast_d * 0.5) * 0.4
    beam = V(P, np.full(nb, 880.0)) * env(nb, 0.005, 0.05, 0.3, blast_d * 0.4) * 0.25
    return mix(whine, at(mix(blast, sizzle, beam), ch))


def k_plate(P, d):
    """A mirror plate raised (Mirror Plate): a heavy plate clank and a bright
    ringing shimmer that holds."""
    n = int(SR * d)
    clank = lp2(noise(0.05), 1800) * perc(int(SR * 0.05), decay=0.015) * 1.1
    ring = fm(np.full(n, 523.0), 2.76, 2.5 * perc(n, decay=0.1)) * env(n, 0.005, d * 0.3, 0.4, d * 0.5) * 0.4
    return mix(clank, at(ring, 0.01), N(P, d) * env(n, 0.02, d * 0.3, 0.1, d * 0.3) * 0.1)


def k_dome(P, d):
    """A dome of light going up (White Out, Oasis): a soft swell that blooms
    into a wide shimmering chord."""
    n = int(SR * d)
    swell = V(P, sweep(110, 330, d)) * env(n, d * 0.4, d * 0.3, 0.3, d * 0.3) * 0.4
    chord = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([392, 494, 587, 784]))
    bloom = chord * env(n, d * 0.35, d * 0.3, 0.3, d * 0.35) * 0.3
    air = bandpass(noise(d), 2500, 9000) * env(n, d * 0.3, d * 0.3, 0.2, d * 0.3) * 0.2
    return mix(swell, bloom, air)


def k_decoy(P, d):
    """A decoy splitting off (Double): the same note twice, the second a beat
    late and detuned, like an echo stepping away."""
    n = int(SR * d)
    a = V(P, sweep(700, 900, d)) * env(n, 0.01, d * 0.4, 0.2, d * 0.3) * 0.35
    b = V(P, sweep(712, 930, d)) * env(n, 0.01, d * 0.4, 0.2, d * 0.3) * 0.25
    return mix(a, at(b, 0.09), at(highpass(noise(0.2), 4000) * env(int(SR * 0.2), 0.02, 0.08, 0.2, 0.08) * 0.2, 0.05))


KINDS = {
    "skillshot": (k_skillshot, 0.34), "dash": (k_dash, 0.38), "area": (k_area, 0.55),
    "empower": (k_empower, 0.42), "shield": (k_shield, 0.7), "ally_shield": (k_shield, 0.7),
    "ally_heal": (k_heal, 0.8), "engage_dash": (k_engage, 0.5), "hook": (k_hook, 0.45),
    "field": (k_field, 0.9), "haste": (k_haste, 0.45), "repulse": (k_repulse, 0.6), "blink": (k_blink, 0.35),
    "pin_shot": (k_skillshot, 0.4), "ally_pull": (k_hook, 0.5), "corridor": (k_dash, 0.7),
    "global_sight_cap": (k_field, 0.9),
    "ally_link": (k_hook, 0.5), "beacon": (k_field, 0.9), "scatter": (k_blink, 0.4), "reform": (k_blink, 0.35),
    "flock_strike": (k_engage, 0.6), "wall": (k_shield, 0.7), "dock_ring": (k_repulse, 0.7),
    "guard_allies": (k_guard, 0.8), "cone": (k_cone, 0.4), "wave": (k_wave, 1.1),
    "belt_lend": (k_lend, 0.6), "belt_grow": (k_heliopause, 0.9), "storm": (k_storm, 0.8),
    "flashover": (k_flashover, 0.6), "burnout": (k_burnout, 0.55),
    "orbit_lock": (k_hook, 0.6), "parry": (k_guard, 0.6), "even_scales": (k_field, 0.9),
    "long_jump": (k_jump, 1.1), "flare_aura": (k_area, 0.7),
    "ally_swap": (k_swap, 0.4), "quantum_pair": (k_entangle, 0.9), "bounce_signal": (k_bounce, 0.45),
    "broadcast": (k_broadcast, 0.9), "planet_align": (k_align, 0.4), "planet_spin": (k_orbit_spin, 0.6),
    "grand_orrery": (k_orrery, 0.9),
    "mark_step": (k_blink, 0.4), "nightfall": (k_area, 0.8), "rail_slide": (k_dash, 0.5),
    "slip": (k_dash, 0.32), "image_swap": (k_blink, 0.38), "light_delay": (k_field, 0.8),
    "pet_leap": (k_engage, 0.5), "pet_frenzy": (k_haste, 0.5), "pet_heel": (k_shield, 0.7), "pet_grow": (k_area, 0.6),
    "supply_drop": (k_drop, 0.75), "sight_boost": (k_sonar, 0.7), "fortify": (k_fortify, 0.55),
    "ram": (k_ram, 0.55), "anchor": (k_anchor, 0.8), "gather": (k_gather, 0.6),
    "mirror": (k_mirror, 0.45), "mirror_step": (k_mirror_step, 0.4), "laser": (k_laser, 1.3),
    "mirror_plate": (k_plate, 0.6), "dome": (k_dome, 0.9), "decoy": (k_decoy, 0.5),
    "delayed_shot": (k_delayed, 0.6), "beam": (k_beam, 0.5), "lens": (k_lens, 0.6),
    "channel_beam": (k_channel_beam, 1.2), "replay": (k_replay, 0.6), "dual_stance": (k_dual, 0.9),
}


# Abilities with their own sound instead of their kind's (a kind shared with
# the same Voyager's ultimate, or one that reads wrong): id -> {key: (fn, d)}.
def k_lockpoint(P, d):
    """Lagrange's Lock Point: a rising gyro whine as the field charges, then a
    hard clamp and a low inward drag as enemies are pulled to the still point."""
    pre = int(SR * 0.3)
    whine = osc(sweep(300, 900, 0.3), shape="tri") * np.linspace(0, 1, pre) ** 2 * 0.25
    m = int(SR * (d - 0.3))
    clamp = drive(osc(sweep(180, 60, d - 0.3), shape="square", pw=0.4), 2) * perc(m, decay=0.08) * 0.45
    drag = lp2(noise(d - 0.3), sweep(2400, 200, d - 0.3)) * env(m, 0.01, 0.2, 0.4, 0.3) * 0.4
    return mix(whine, at(mix(clamp, drag), 0.3))


def k_coorbit(P, d):
    """Lagrange's Co-Orbit: a soft shield bloom with two notes circling each other."""
    n = int(SR * d)
    bloom = lp2(noise(d), sweep(600, 4000, d)) * env(n, 0.05, 0.3, 0.3, 0.3) * 0.25
    a = fm(sweep(520, 780, d), 2.0, 0.4) * env(n, 0.02, 0.3, 0.5, 0.3) * 0.2
    b = fm(sweep(780, 520, d), 2.0, 0.4) * env(n, 0.02, 0.3, 0.5, 0.3) * 0.2
    return mix(bloom, a, b)


def k_mooring(P, d):
    """Lagrange's Mooring Line: a cable whip, a heavy anchor thunk and a buoy bell."""
    whip = bandpass(noise(0.18), 1200, sweep(6000, 1500, 0.18)) * env(int(SR * 0.18), 0.005, 0.1, 0.3, 0.3) * 0.5
    m = int(SR * (d - 0.15))
    thunk = drive(osc(sweep(140, 45, d - 0.15), shape="sine"), 3) * perc(m, decay=0.15) * 0.7
    return mix(whip, at(thunk, 0.15))


def k_transfer(P, d):
    """Lagrange's Transfer Orbit: the gyro spins up through the wind-up into a
    launch roar that drops away into the distance."""
    n = int(SR * d)
    spin = osc(sweep(80, 700, d), shape="saw") * env(n, 0.3, 0.3, 0.5, 0.2) * 0.18
    roar = lp2(noise(d), sweep(400, 5000, d)) * env(n, 0.5, 0.2, 0.5, 0.3) * 0.4
    return mix(spin, roar)


def p_orbit_land(P):  # Lagrange, Transfer Orbit landing: a deep shock and ringing buoys
    d = 0.8
    n = int(SR * d)
    boom = drive(osc(sweep(90, 22, d), shape="sine"), 3) * perc(n, decay=0.3)
    ring = mix(*[at(fm(np.full(int(SR * 0.5), f), 2.76, 1.0, 0.4) * perc(int(SR * 0.5), decay=0.2) * 0.15, k * 0.06) for k, f in enumerate([620, 740, 930])])
    return space(mix(boom, ring, at(P["motif"](P, 1.0) * 0.3, 0.05)), P["tail"])


def k_molten_breach(P, d):
    """Shear's Molten Breach: the revved saw lets go. A motor roar lunging
    forward, a grinding metal shriek as the blade cuts through, and a heavy
    molten whoomp as the seam catches fire behind."""
    n = int(SR * d)
    x = np.linspace(0.0, 1.0, n, endpoint=False)
    # Saw motor at full tilt, dropping as it bites.
    motor_f = 150.0 * (1.0 + 0.25 * np.exp(-x * 6.0))
    motor = lp2(osc(motor_f, shape="saw") + osc(motor_f * 1.5, shape="saw") * 0.5, 2200) * env(n, 0.005, 0.25, 0.4, 0.25) * 0.45
    rush = k_dash(P, min(d, 0.5)) * 0.9
    m = int(SR * 0.45)
    shriek = fm(sweep(2400, 1500, 0.45), 1.33, 4.0) * env(m, 0.004, 0.12, 0.3, 0.2) * 0.22
    grind = bandpass(noise(0.45), 2500, 9000) * (0.5 + 0.5 * (np.sin(phase(np.full(m, 38.0))) > 0)) * env(m, 0.005, 0.2, 0.3, 0.15) * 0.35
    q = int(SR * 0.6)
    whoomp = mix(drive(osc(sweep(120, 38, 0.6), shape="sine"), 2.5) * perc(q, decay=0.18) * 0.7,
                 lp2(noise(0.6), sweep(2500, 400, 0.6)) * perc(q, decay=0.2) * 0.5)
    return mix(drive(motor, 1.8), rush, at(shriek, 0.06), at(grind, 0.06), at(whoomp, 0.18))


# ---- Summit (formerly Apogee): a Home mountaineer. Ice axe, blasting charge,
# crampons, grapple line. Rock and snow, not engines.

def _crunch(d, lo=700, hi=5000):
    n = int(SR * d)
    rng_l = np.random.default_rng(int(d * 1000) + lo)
    grains = np.zeros(n)
    idx = rng_l.choice(n, max(8, int(d * 160)), replace=False)
    grains[idx] = rng_l.uniform(-1, 1, len(idx))
    return mix(bandpass(grains, lo, hi) * 2.5, bandpass(noise(d), lo, hi) * 0.35)


def k_rockfall(P, d):
    """Summit's Rockfall: a lit fuse fizzing through the 0.5 s throw, then a
    deep blast and rock and snow rumbling down."""
    f = int(SR * 0.45)
    fizz = bandpass(noise(0.45), 3500, 9000) * (0.6 + 0.4 * np.sin(phase(np.full(f, 33.0)))) * env(f, 0.02, 0.1, 0.7, 0.05) * 0.3
    m = int(SR * (d - 0.45))
    blast = mix(drive(osc(sweep(95, 28, d - 0.45), shape="sine"), 3) * perc(m, decay=0.22) * 0.9,
                lp2(noise(d - 0.45), sweep(5000, 300, d - 0.45)) * perc(m, decay=0.12) * 0.6)
    rumble = lp2(noise(d - 0.45), 350) * env(m, 0.05, 0.2, 0.6, 0.35) * 0.7
    rocks = mix(*[at(drive(osc(sweep(220 + 60 * k, 70, 0.12), shape="sine"), 2) * perc(int(SR * 0.12), decay=0.04) * (0.45 - 0.05 * k), 0.08 + 0.07 * k) for k in range(5)])
    snow = _crunch(d - 0.45) * env(m, 0.05, 0.2, 0.4, 0.3) * 0.35
    return mix(fizz, at(mix(blast, rumble, rocks, snow), 0.45))


def k_axedrop(P, d):
    """Summit's Axe Drop: a two-handed wind-up whoosh, a hard axe slam and the
    ground cracking forward."""
    w = int(SR * 0.25)
    whoosh = bandpass(noise(0.25), sweep(300, 1800, 0.25), sweep(1200, 5000, 0.25)) * np.linspace(0, 1, w) ** 2 * 0.5
    m = int(SR * (d - 0.25))
    slam = mix(drive(osc(sweep(150, 40, d - 0.25), shape="sine"), 3) * perc(m, decay=0.12) * 0.9,
               fm(np.full(m, 1300.0), 2.41, 2.0 * perc(m, decay=0.03)) * perc(m, decay=0.07) * 0.2)
    cracks = mix(*[at(highpass(noise(0.03), 1200) * perc(int(SR * 0.03), decay=0.007) * (0.8 - 0.12 * k), 0.03 + 0.045 * k) for k in range(6)])
    return mix(whoosh, at(mix(slam, cracks, _crunch(d - 0.25) * perc(m, decay=0.1) * 0.3), 0.25))


def k_bound(P, d):
    """Summit's Bound: a boot scuff on the spring, an airy whoosh, then a
    crampon crunch and skid on landing."""
    scuff = bandpass(noise(0.08), 400, 2500) * perc(int(SR * 0.08), decay=0.03) * 0.6
    a = int(SR * 0.3)
    air = bandpass(noise(0.3), sweep(500, 2500, 0.3), sweep(2000, 6000, 0.3)) * np.sin(np.linspace(0, np.pi, a)) ** 2 * 0.4
    m = int(SR * (d - 0.32))
    land = mix(drive(osc(sweep(120, 50, d - 0.32), shape="sine"), 2.5) * perc(m, decay=0.07) * 0.7,
               _crunch(d - 0.32, 1500, 8000) * env(m, 0.003, 0.08, 0.4, 0.15) * 0.6)
    return mix(scuff, at(air, 0.04), at(land, 0.32))


def k_peakdrop(P, d):
    """Summit's Peak Drop rise: the grapple launcher pops, the line zips taut,
    and a rush of wind carries Summit up out of sight."""
    pop = mix(drive(osc(sweep(260, 90, 0.08), shape="sine"), 2.5) * perc(int(SR * 0.08), decay=0.02) * 0.8,
              highpass(noise(0.05), 2000) * perc(int(SR * 0.05), decay=0.01) * 0.5)
    z = int(SR * 0.35)
    zip_ = mix(bandpass(noise(0.35), sweep(1500, 6000, 0.35), sweep(3000, 10000, 0.35)) * env(z, 0.01, 0.1, 0.6, 0.1) * 0.35,
               osc(sweep(400, 1800, 0.35), shape="tri") * env(z, 0.01, 0.1, 0.5, 0.1) * 0.12)
    twang = fm(np.full(int(SR * 0.4), 196.0), 1.5, 1.2) * perc(int(SR * 0.4), decay=0.12) * 0.3
    m = int(SR * (d - 0.2))
    rush = bandpass(noise(d - 0.2), sweep(300, 2500, d - 0.2), sweep(1200, 7000, d - 0.2)) * env(m, 0.08, 0.3, 0.6, 0.4) * 0.6
    return mix(pop, at(zip_, 0.05), at(twang, 0.38), at(rush, 0.2))


def p_peak_land(P):  # Summit, Peak Drop landing: a falling whistle over the 0.75 s warning, then rock, snow and a low boom
    w = 0.75
    nw = int(SR * w)
    whistle = mix(osc(sweep(2400, 700, w), shape="sine") * np.linspace(0.1, 1, nw) ** 1.5 * 0.22,
                  bandpass(noise(w), sweep(800, 300, w), sweep(4000, 1500, w)) * np.linspace(0, 1, nw) ** 2 * 0.35)
    d = 1.0
    n = int(SR * d)
    boom = drive(osc(sweep(85, 22, d), shape="sine"), 3) * perc(n, decay=0.3)
    burst = lp2(noise(0.6), sweep(6000, 400, 0.6)) * perc(int(SR * 0.6), decay=0.14) * 0.7
    rocks = mix(*[at(drive(osc(sweep(200 + 50 * k, 60, 0.14), shape="sine"), 2) * perc(int(SR * 0.14), decay=0.05) * 0.35, 0.05 + 0.06 * k) for k in range(5)])
    snow = _crunch(0.8) * env(int(SR * 0.8), 0.01, 0.2, 0.3, 0.4) * 0.4
    return space(mix(whistle, at(mix(boom, burst, rocks, snow, P["motif"](P, 1.0) * 0.3), w)), P["tail"])


def p_second_wind(P):  # Summit, Second Wind: buckle clack, pack shell thump, a deep relieved breath in
    clack = mix(fm(np.full(int(SR * 0.06), 2600.0), 1.41, 1.5) * perc(int(SR * 0.06), decay=0.01) * 0.4,
                highpass(noise(0.03), 3000) * perc(int(SR * 0.03), decay=0.006) * 0.4)
    m = int(SR * 0.3)
    thump = mix(drive(osc(sweep(110, 50, 0.3), shape="sine"), 2) * perc(m, decay=0.07) * 0.7,
                bandpass(noise(0.3), 200, 1200) * perc(m, decay=0.05) * 0.4)
    b = 0.75
    nb = int(SR * b)
    breath = bandpass(noise(b), sweep(500, 1400, b), sweep(1800, 4200, b)) * env(nb, 0.35, 0.2, 0.6, 0.15) * 0.5
    glow = osc(sweep(330, 495, b), shape="sine") * env(nb, 0.3, 0.2, 0.4, 0.2) * 0.12
    return space(mix(clack, at(clack * 0.6, 0.07), at(thump, 0.12), at(mix(breath, glow), 0.3)), P["tail"] * 0.7)


def summit_attack(P, ranged):  # Summit: a short ice-axe chop with a metal ring and a snow crunch
    d = 0.2
    n = int(SR * d)
    swish = bandpass(noise(d), 800, sweep(2000, 6000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.5
    chop = drive(osc(sweep(240, 120, 0.12), shape="sine"), 2) * perc(int(SR * 0.12), decay=0.03) * 0.6
    return space(mix(swish, at(chop, 0.06), at(P["motif"](P, 0.6), 0.06) * 0.7), P["tail"] * 0.5)


def summit_death(P):  # Summit: the axe clatters down, a tired exhale, rope sliding loose
    clat = mix(*[at(fm(np.full(int(SR * 0.18), f), 2.41, 1.8) * perc(int(SR * 0.18), decay=0.04) * (0.35 - 0.07 * k), t)
                 for k, (f, t) in enumerate([(1500, 0.0), (1900, 0.13), (1300, 0.22), (1700, 0.28)])])
    thud = drive(osc(sweep(130, 50, 0.25), shape="sine"), 2) * perc(int(SR * 0.25), decay=0.06) * 0.5
    e = 0.9
    ne = int(SR * e)
    exhale = bandpass(noise(e), sweep(1600, 500, e), sweep(4000, 1500, e)) * env(ne, 0.05, 0.3, 0.5, 0.4) * 0.4
    r = 0.7
    nr = int(SR * r)
    rope = bandpass(noise(r), 1200, 5000) * (0.5 + 0.5 * np.sin(phase(np.full(nr, 17.0))) ** 2) * env(nr, 0.1, 0.2, 0.5, 0.3) * 0.3
    return space(mix(clat, at(thud, 0.05), at(exhale, 0.35), at(rope, 0.55)), P["tail"] + 0.15, 1.3)


# Voyagers whose attack and death are written by hand instead of the shared recipe.
OWN_ATTACK = {"summit": lambda P: summit_attack(P, False)}
OWN_DEATH = {"summit": summit_death}
# ---- Strafe, The Double Tap: twin burst-fire SMGs. Every attack is a
# three-round burst from one gun, alternating Right then Left; the Right gun
# is pitched lower than the Left so the alternation reads by ear.

def _smg_shot(P, f, d=0.055):
    """One SMG round: a sharp noise crack, a pitched body thump at `f` and a
    short mechanical tick."""
    n = int(SR * d)
    crack = bandpass(noise(d), 1200, 9000) * perc(n, decay=0.008)
    body = drive(osc(sweep(f * 2.2, f, d), shape="square", pw=0.4), 1.8) * perc(n, decay=0.014) * 0.55
    tick = highpass(noise(0.01), 5000) * perc(int(SR * 0.01), decay=0.002) * 0.4
    return mix(crack, body, at(tick, 0.004))


def _burst(P, f, gap=0.048, rounds=3, start=0.0, spread=1.0):
    """A tight burst: `rounds` shots `gap` s apart, the last a hair softer."""
    return mix(*[at(_smg_shot(P, f * (1.0 + 0.015 * k * spread)) * (1.0 - 0.08 * k), start + k * gap) for k in range(rounds)])


GUN_RIGHT = 150.0  # Right gun: lower, heavier
GUN_LEFT = 240.0   # Left gun: higher, snappier


def a_strafe_right(P):  # Right gun burst (the first attack of each pair)
    return space(_burst(P, GUN_RIGHT), P["tail"] * 0.5)


def a_strafe_left(P):  # Left gun burst
    return space(_burst(P, GUN_LEFT), P["tail"] * 0.5)


def a_strafe_both(P):  # Both guns at once (Slide Step's reload, Overclock): two bursts interleaved
    return space(mix(_burst(P, GUN_RIGHT), _burst(P, GUN_LEFT, start=0.022) * 0.9), P["tail"] * 0.55)


def k_slide_step(P, d):
    """Strafe's Slide Step: a boot scrape and low slide whoosh, then both
    mags slapping home one after the other and a bolt rack."""
    n = int(SR * d)
    scrape = bandpass(noise(d), 800, sweep(5000, 1500, d)) * env(n, 0.005, d * 0.5, 0.3, d * 0.3) * 0.55
    whoosh = k_dash(P, d) * 0.7
    mag = lambda: mix(bandpass(noise(0.035), 700, 3500) * perc(int(SR * 0.035), decay=0.007),
                      fm(np.full(int(SR * 0.05), 320.0), 1.41, 2.5) * perc(int(SR * 0.05), decay=0.012) * 0.45)
    rack = mix(bandpass(noise(0.03), 2000, 8000) * perc(int(SR * 0.03), decay=0.005),
               at(bandpass(noise(0.025), 2500, 9000) * perc(int(SR * 0.025), decay=0.004), 0.05)) * 0.7
    return mix(scrape, whoosh, at(mag(), d * 0.55), at(mag(), d * 0.55 + 0.07), at(rack, d * 0.55 + 0.14))


def k_hot_mags(P, d):
    """Strafe's Hot Mags: two hot mags slammed in, a rising heat whine and a
    sizzle as the barrels warm up."""
    n = int(SR * d)
    slam = mix(*[at(mix(bandpass(noise(0.04), 600, 3000) * perc(int(SR * 0.04), decay=0.008),
                        fm(np.full(int(SR * 0.06), 280.0 + 60 * k), 1.41, 2.5) * perc(int(SR * 0.06), decay=0.015) * 0.5), 0.07 * k) for k in range(2)])
    whine = lp2(osc(sweep(500, 2400, d), shape="saw"), 5000) * env(n, 0.05, d * 0.6, 0.4, d * 0.3) * 0.18
    sizzle = bandpass(noise(d), 4000, 10000) * env(n, 0.1, d * 0.4, 0.5, d * 0.3) * 0.25
    return mix(slam, at(mix(whine, sizzle), 0.1))


def k_pin_down(P, d):
    """Strafe's Pin Down: a heavy close burst (both guns, slugs) with a
    concussive thump that shoves the target back."""
    n = int(SR * d)
    heavy = mix(*[at(_smg_shot(P, 110.0, 0.09) * 1.2, k * 0.06) for k in range(3)])
    thump = drive(osc(sweep(140, 40, 0.3), shape="sine"), 3.0) * perc(int(SR * 0.3), decay=0.09) * 0.8
    shove = lp2(noise(d), sweep(4000, 300, d)) * env(n, 0.005, d * 0.3, 0.2, d * 0.4) * 0.4
    return mix(heavy, at(thump, 0.13), at(shove, 0.13))


def k_overclock(P, d):
    """Strafe's Overclock: both guns' motors spin up into a high whine, a
    double bolt rack, then a long twin rattle as both guns open up."""
    n = int(SR * d)
    spin = lp2(osc(sweep(120, 1400, d * 0.5), shape="saw") + osc(sweep(180, 2100, d * 0.5), shape="square", pw=0.3) * 0.5, 5000)
    spin = spin * env(int(SR * d * 0.5), d * 0.3, d * 0.15, 0.6, 0.05) * 0.25
    rack = mix(bandpass(noise(0.03), 2000, 8000) * perc(int(SR * 0.03), decay=0.005),
               at(bandpass(noise(0.03), 2500, 9000) * perc(int(SR * 0.03), decay=0.005), 0.06))
    rattle = mix(_burst(P, GUN_RIGHT, gap=0.042, rounds=6), _burst(P, GUN_LEFT, gap=0.042, rounds=6, start=0.021) * 0.9) * 0.8
    hold = lp2(osc(np.full(n, 1400.0), shape="saw"), 4000) * env(n, d * 0.45, 0.05, 0.5, d * 0.4) * 0.1
    return mix(spin, hold, at(rack, d * 0.48), at(rattle, d * 0.58))


def d_strafe(P):
    """Strafe's death: the guns clatter to the deck and slide away, and the
    visor's ammo counter blinks twice and goes dark at 00."""
    d = 1.3
    n = int(SR * d)
    fall = V(P, sweep(440, 55, 0.7)) * env(int(SR * 0.7), 0.01, 0.35, 0.3, 0.3) * 0.35
    clatter = mix(*[at(mix(bandpass(noise(0.05), 1500, 7000) * perc(int(SR * 0.05), decay=0.01),
                           fm(np.full(int(SR * 0.12), f), 2.76, 2.0) * perc(int(SR * 0.12), decay=0.03) * 0.3), t)
                    for t, f in [(0.12, 900.0), (0.2, 1250.0), (0.34, 1050.0), (0.41, 1400.0)]])
    slide = bandpass(noise(0.4), 2000, 6000) * env(int(SR * 0.4), 0.02, 0.2, 0.3, 0.15) * 0.25
    blink = lambda f: osc(np.full(int(SR * 0.09), f), shape="square", pw=0.5) * env(int(SR * 0.09), 0.003, 0.03, 0.7, 0.02) * 0.18
    out = mix(fall, clatter, at(slide, 0.45), at(blink(1760.0), 0.75), at(blink(1760.0), 0.92), at(blink(880.0), 1.09))
    return space(out[:n] if len(out) > n else out, P["tail"] + 0.15, 1.2)


def p_tally(P):  # Strafe, Tally: a knife-scratch tick on the grip and a small bright counter chirp
    d = 0.3
    scratch = bandpass(noise(0.08), 3000, 9000) * env(int(SR * 0.08), 0.005, 0.05, 0.2, 0.02) * 0.4
    m = int(SR * 0.12)
    chirp = mix(osc(np.full(m, 1975.0), shape="square", pw=0.4) * perc(m, decay=0.04) * 0.2,
                at(osc(np.full(m, 2637.0), shape="square", pw=0.4) * perc(m, decay=0.05) * 0.2, 0.06))
    return space(mix(scratch, at(chirp, 0.07)), P["tail"] * 0.5)


def p_true_shot(P):  # Strafe at 60 Tally: a Right-gun round that rings through armor
    d = 0.35
    n = int(SR * d)
    ring = fm(np.full(n, 1100.0), 2.0, 1.5) * perc(n, decay=0.1) * 0.35
    return space(mix(_smg_shot(P, GUN_RIGHT), ring), P["tail"] * 0.5)


# ------------------------------------------------------------------ Epoch
# The Master Clock: clockwork and bells, original synthesis. Clocks tick on
# enemies, Wind Up winds them, Midnight makes them all strike.

def _epoch_tick(f, dur=0.03):
    n = int(SR * dur)
    return fm(np.full(n, float(f)), 3.7, 3.0) * perc(n, decay=0.006)


def k_second_hand(P, d):
    """Second Hand (Q): a long metal clock hand spinning end over end, a
    whirr that pulses with each turn."""
    n = int(SR * d)
    spin = 0.5 + 0.5 * np.sin(phase(sweep(14.0, 22.0, d))) ** 2
    whirr = bandpass(noise(d), 1800, 6000) * spin * env(n, 0.01, d * 0.5, 0.5, d * 0.3) * 0.6
    tone = fm(sweep(900, 700, d), 3.5, 1.5) * spin * env(n, 0.01, d * 0.5, 0.4, d * 0.3) * 0.25
    flick = _epoch_tick(2600) * 0.6
    return mix(flick, whirr, tone)


def k_wind_up(P, d):
    """Wind Up (W): ratchet clicks as the key turns, then the spring
    'thung' when the zone lands 0.6 s after the cast."""
    clicks = mix(*[at(_epoch_tick(1700 + 90 * k, 0.025) * (0.5 + 0.06 * k), 0.05 * k) for k in range(11)])
    return mix(clicks * 0.8, at(p_epoch_wind_land(P), 0.6))


def p_epoch_wind_land(P):  # Epoch, Wind Up landing: a spring released, a low 'thung' with a ring
    d = 0.55
    n = int(SR * d)
    f = sweep(240, 150, d) * (1 + 0.04 * np.sin(phase(np.full(n, 18.0))) * np.linspace(1, 0, n))
    thung = fm(f, 2.01, 2.5 * perc(n, decay=0.12)) * perc(n, decay=0.22)
    twang = lp2(osc(f * 2, shape="saw"), 2500) * perc(n, decay=0.08) * 0.3
    return mix(thung * 0.8, twang, _epoch_bell(1320, 0.5, 0.15) * 0.2)


def k_leap_second(P, d):
    """Leap Second (E): tick, a skipped beat of silence, then tock where
    she lands."""
    tock = mix(_epoch_tick(1300, 0.05) * 0.9, lp2(noise(0.05), 1500) * perc(int(SR * 0.05), decay=0.01) * 0.4)
    return mix(_epoch_tick(2200, 0.04), at(tock, 0.28), at(_epoch_bell(2640, 0.2, 0.05) * 0.15, 0.28))


def k_midnight(P, d):
    """Midnight (R): the clock mechanism whirring up over the 1 s delay,
    gears speeding into a single deep toll as the hands meet at twelve.
    Each clock's own strike is epoch_r_strike."""
    w = 1.0
    n = int(SR * w)
    times = np.cumsum(np.linspace(0.09, 0.012, 40))
    gears = mix(*[at(_epoch_tick(1500 + 40 * (k % 4), 0.02) * (0.3 + 0.5 * k / 40), float(t)) for k, t in enumerate(times) if t < w])
    whirr = fm(sweep(120, 480, w), 3.5, 1.2) * (0.6 + 0.4 * np.sin(phase(sweep(6.0, 40.0, w)))) * np.linspace(0, 1, n) ** 2 * 0.35
    return mix(gears * 0.7, whirr, at(p_epoch_r_strike(P), w))


def p_epoch_r_strike(P):  # Epoch, a clock struck by Midnight: a deep bell toll with a ring of light
    d = 2.0
    toll = _epoch_bell(110, d, 0.7)
    hum = osc(55, d, "sine") * perc(int(SR * d), decay=0.6) * 0.4
    shimmer = _epoch_bell(1760, 0.8, 0.15) * 0.15
    return space(mix(toll, hum, at(shimmer, 0.01)), 0.4, 1.4)


def p_epoch_q_hit(P):  # Epoch, a clock set or extended on a target: a clean clack as it sets
    clack = mix(_epoch_tick(1800, 0.04), _epoch_tick(900, 0.05) * 0.6,
                bandpass(noise(0.03), 2000, 7000) * perc(int(SR * 0.03), decay=0.005) * 0.5)
    return mix(clack, at(_epoch_bell(2640, 0.3, 0.08) * 0.2, 0.01))


def p_epoch_tick(P):  # Epoch, a clock running on a target: one quiet tick-tock per second
    return mix(_epoch_tick(2000), at(_epoch_tick(1500) * 0.8, 0.5))


def p_epoch_tick_fast(P):  # Epoch, a clock's last second: four quick ticks, rising
    return mix(*[at(_epoch_tick(2000 + 120 * k) * (0.8 + 0.07 * k), 0.25 * k) for k in range(4)])


def d_epoch(P):  # Epoch's death: a mainspring unwinding, the ticks slowing, then silence
    d = 1.0
    n = int(SR * d)
    f = sweep(900, 120, d)
    unwind = fm(f, 2.01, 1.5) * (0.5 + 0.5 * np.sin(phase(sweep(30.0, 4.0, d)))) * env(n, 0.005, 0.2, 0.5, 0.6) * 0.35
    rattle = bandpass(noise(d), 1500, 6000) * (np.sin(phase(sweep(40.0, 6.0, d))) > 0.6) * np.linspace(0.6, 0.0, n) * 0.4
    times = np.cumsum([0.0, 0.18, 0.24, 0.32, 0.44, 0.62])
    ticks = mix(*[at(_epoch_tick(1800 - 120 * k) * (0.9 - 0.13 * k), 0.15 + float(t)) for k, t in enumerate(times)])
    return space(mix(unwind, rattle, ticks), 0.3, 1.2)


def _epoch_strike(chimes):
    def fn(P):  # Epoch, Strike the Hour: a bright bell with a glass crack; deeper and fuller per chime
        f = [1320, 990, 784, 587][chimes - 1]
        d = 0.7 + 0.25 * chimes
        bells = [at(_epoch_bell(f * (1.0 + 0.002 * k), d, 0.25 + 0.06 * chimes) * (1.0 - 0.15 * k), 0.07 * k) for k in range(chimes)]
        m = int(SR * 0.18)
        crack = mix(bandpass(noise(0.18), 2500, 10000) * perc(m, decay=0.03),
                    fm(np.full(m, 3100.0), 3.17, 2.5) * perc(m, decay=0.04) * 0.4) * (0.5 + 0.1 * chimes)
        body = osc(f / 4, d, "sine") * perc(int(SR * d), decay=0.15 * chimes) * 0.12 * chimes
        return space(mix(*bells, crack, body), 0.3, 1.0 + 0.1 * chimes)
    return fn


OWN_ABILITIES = {
    "beepis": {"R": (k_longhaul_lock, 0.8)},
    "lagrange": {"Q": (k_lockpoint, 0.7), "W": (k_coorbit, 0.6), "E": (k_mooring, 0.5), "R": (k_transfer, 1.1)},
    "coil": {"Q": (k_spin, 0.5), "W": (k_slam, 0.6)},
    "monolith": {"Q": (k_gravwell, 0.6), "E": (k_hookthrow, 0.5), "R": (k_singularity, 1.15)},
    "comet": {"Q": (k_iceshard, 0.36), "W": (k_frostshell, 0.7), "E": (k_tailspin, 0.5), "R": (k_longburn, 1.0)},
    "magnetar": {"Q": (k_fieldline, 0.38), "W": (k_magrepulse, 0.6), "E": (k_attract, 0.75), "R": (k_neutroncore, 1.3)},
    "meridian": {"Q": (k_drawroute, 0.45), "W": (k_waypoint, 0.5), "E": (k_fence, 0.6), "R": (k_primemeridian, 1.0)},
    "gyre": {"R": (k_redspot, 1.1)},
    # Backward escapes read as a recoil, not a forward dash.
    "tachyon": {"E": (k_blink, 0.3)},
    # Cadence's Static is a silencing line, not Ion's storm: a short jam burst.
    "cadence": {"E": (k_cone, 0.4)},
    "sable": {"R": (k_nightfall, 0.8)},
    "ferrite": {"E": (k_dash, 0.5), "R": (k_slam_magnet, 0.8)},
    "redshift": {"E": (k_blink, 0.38), "R": (k_light_delay, 0.9)},
    # Molten Breach: a revved saw ramming through (the rev itself is charge.py).
    "shear": {"R": (k_molten_breach, 0.75)},
    "summit": {"Q": (k_rockfall, 1.05), "W": (k_axedrop, 0.6), "E": (k_bound, 0.55), "R": (k_peakdrop, 0.85)},
    "strafe": {"Q": (k_slide_step, 0.42), "W": (k_hot_mags, 0.55), "E": (k_pin_down, 0.55), "R": (k_overclock, 1.1)},
    "epoch": {"Q": (k_second_hand, 0.35), "W": (k_wind_up, 0.6), "E": (k_leap_second, 0.35), "R": (k_midnight, 1.0)},
}

# Voyagers with their own basic attack or death sound in place of the generic one.
OWN_ATTACK["strafe"] = a_strafe_right
OWN_DEATH["strafe"] = d_strafe


# ---- Umbra (Drifter eclipse Warden) and Kessler (Kestrel debris Mage)

def _crackle(d, n, lo=3000, hi=9000, g=0.4):
    return mix(*[at(bandpass(noise(0.012), lo, hi) * perc(int(SR * 0.012), decay=0.003) * g, d * k / n + 0.007 * (k % 3)) for k in range(n)])


def k_umbra_corona_snap(P, d):  # Corona Snap: a backhand whoosh into a solar crackle snap
    whoosh = bandpass(noise(0.18), sweep(500, 2500, 0.18), sweep(1500, 6000, 0.18)) * env(int(SR * 0.18), 0.03, 0.08, 0.4, 0.05) * 0.4
    snap = mix(osc(sweep(300, 70, 0.15), shape="sine") * perc(int(SR * 0.15), decay=0.04) * 0.8,
               bandpass(noise(0.05), 1500, 8000) * perc(int(SR * 0.05), decay=0.01) * 0.6)
    return mix(whoosh, at(snap, 0.15), at(_crackle(0.25, 8), 0.17))


def k_umbra_totality(P, d):  # Totality: a deep gong with a bright shimmer as the shield splits
    n = int(SR * 1.2)
    gong = mix(fm(np.full(n, 110.0), 1.41, 1.6) * perc(n, decay=0.45) * 0.5, osc(np.full(n, 55.0), shape="sine") * perc(n, decay=0.5) * 0.4)
    shim = fm(sweep(1800, 3200, 0.7), 2.0, 0.6) * env(int(SR * 0.7), 0.05, 0.2, 0.4, 0.3) * 0.15
    return mix(gong, at(shim, 0.05))


def k_umbra_eclipse_step(P, d):  # Eclipse Step: a whoosh into shadow, a muffled thud on arrival
    thud = lp2(mix(osc(sweep(160, 45, 0.25), shape="sine") * perc(int(SR * 0.25), decay=0.07), noise(0.1) * perc(int(SR * 0.1), decay=0.02) * 0.5), 900)
    return mix(k_dash(P, 0.3) * 0.8, at(thud, 0.26))


def k_umbra_full_eclipse(P, d):  # Full Eclipse: a sucked-in silence, then a heavy boom and a ringing rim
    suck = bandpass(noise(0.5), sweep(6000, 300, 0.5), sweep(9000, 800, 0.5)) * env(int(SR * 0.5), 0.3, 0.1, 0.6, 0.08) * 0.3
    boom = mix(osc(sweep(90, 26, 1.2), shape="sine") * perc(int(SR * 1.2), decay=0.45) * 1.1,
               bandpass(noise(0.7), 80, 1800) * perc(int(SR * 0.7), decay=0.25) * 0.7)
    rim = fm(np.full(int(SR * 1.3), 660.0), 1.5, 1.0) * perc(int(SR * 1.3), decay=0.5) * 0.12
    return mix(suck, at(boom, 0.62), at(rim, 0.64))


def a_umbra(P):  # Umbra's gauntlet strike: a heavy plated punch with a faint corona fizz
    hit = mix(osc(sweep(200, 60, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.035) * 0.8,
              bandpass(noise(0.05), 600, 4000) * perc(int(SR * 0.05), decay=0.01) * 0.5)
    return space(mix(hit, at(_crackle(0.1, 3, g=0.25), 0.02)), P["tail"], 0.8)


def p_umbra_passive(P):  # Penumbra: a low hum that rises as the Eclipse shield builds
    d = 0.9
    hum = osc(sweep(60, 120, d), shape="sine") * env(int(SR * d), 0.2, 0.2, 0.6, 0.3) * 0.45
    shim = fm(sweep(1600, 2600, d), 1.5, 0.5) * env(int(SR * d), 0.3, 0.2, 0.4, 0.3) * 0.08
    return space(mix(hum, shim), 0.2, 0.6)


def d_umbra(P):  # Umbra's death: the corona flickers out and he sinks into shadow
    flick = mix(*[at(fm(np.full(int(SR * 0.08), 2200.0 - 300 * k), 1.5, 0.8) * perc(int(SR * 0.08), decay=0.03) * (0.25 - 0.04 * k), 0.1 * k) for k in range(5)])
    sink = V(P, sweep(220, 40, 1.0)) * env(int(SR * 1.0), 0.01, 0.4, 0.3, 0.4) * 0.3
    thud = osc(sweep(120, 35, 0.4), shape="sine") * perc(int(SR * 0.4), decay=0.12) * 0.7
    return space(mix(flick, at(sink, 0.2), at(thud, 0.75)), P["tail"] + 0.1, 1.2)


def k_kessler_shrapnel(P, d):  # Shrapnel Burst: a rising whistle, then a crunching burst of scrap
    whistle = osc(sweep(900, 2600, 0.4), shape="sine") * env(int(SR * 0.4), 0.05, 0.1, 0.6, 0.02) * 0.2
    burst = mix(bandpass(noise(0.3), 800, 7000) * perc(int(SR * 0.3), decay=0.07) * 0.7,
                osc(sweep(160, 50, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.09) * 0.7, _crackle(0.3, 10, 2000, 8000, 0.35))
    return mix(whistle, at(burst, 0.4))


def k_kessler_debris_field(P, d):  # Debris Field: a grinding metal swirl that spins up and settles
    dd = 0.9
    swirl = bandpass(noise(dd), 900, 5000) * env(int(SR * dd), 0.1, 0.3, 0.5, 0.3) * (0.6 + 0.4 * np.sin(np.linspace(0, 40, int(SR * dd)))) * 0.35
    grind = osc(sweep(90, 140, dd), shape="saw") * env(int(SR * dd), 0.1, 0.3, 0.5, 0.3) * 0.08
    return mix(swirl, grind, at(m_scrap(P, 1.0) * 0.6, 0.15))


def k_kessler_clear_orbit(P, d):  # Clear Orbit: a magnetic snap, then a shield hum
    snap = mix(bandpass(noise(0.03), 2500, 10000) * perc(int(SR * 0.03), decay=0.006) * 0.8,
               osc(sweep(1600, 500, 0.06), shape="tri") * perc(int(SR * 0.06), decay=0.015) * 0.4)
    hum = fm(np.full(int(SR * 0.6), 330.0), 2.0, 0.7) * env(int(SR * 0.6), 0.05, 0.2, 0.5, 0.25) * 0.2
    return mix(snap, at(hum, 0.04))


def k_kessler_syndrome(P, d):  # Kessler Syndrome: a glove clap, then a crack per bounce rising in pitch
    clap = mix(bandpass(noise(0.04), 1000, 6000) * perc(int(SR * 0.04), decay=0.008) * 0.8,
               osc(sweep(400, 120, 0.08), shape="sine") * perc(int(SR * 0.08), decay=0.02) * 0.5)
    crack = lambda f: mix(bandpass(noise(0.05), 2000, 11000) * perc(int(SR * 0.05), decay=0.01) * 0.6,
                          fm(np.full(int(SR * 0.12), f), 2.7, 1.0) * perc(int(SR * 0.12), decay=0.04) * 0.2)
    return mix(clap, *[at(crack(700.0 * 1.18 ** k), 0.12 + 0.17 * k) for k in range(5)])


def a_kessler(P):  # Kessler's scrap bolt: a magnetic flick and a small metal ping
    flick = osc(sweep(2400, 900, 0.07), shape="sine") * perc(int(SR * 0.07), decay=0.02) * 0.35
    ping = fm(np.full(int(SR * 0.1), 2600.0), 2.7, 1.0) * perc(int(SR * 0.1), decay=0.03) * 0.25
    return space(mix(flick, at(ping, 0.02), bandpass(noise(0.03), 2000, 8000) * perc(int(SR * 0.03), decay=0.006) * 0.3), P["tail"], 0.8)


def p_kessler_passive(P):  # Cascade: a metallic clink as a shard joins her orbit
    return space(m_scrap(P, 1.0), 0.15, 0.6)


def d_kessler(P):  # Kessler's death: the scrap ring scatters and clatters down, the glove hum dies
    clat = mix(*[at(bandpass(noise(0.05), 1500, 7000) * perc(int(SR * 0.05), decay=0.012) * 0.5, 0.05 + 0.09 * k + 0.02 * (k % 2)) for k in range(7)])
    hum = osc(sweep(140, 40, 0.9), shape="saw") * env(int(SR * 0.9), 0.01, 0.3, 0.4, 0.4) * 0.08
    thud = osc(sweep(120, 40, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.1) * 0.6
    return space(mix(hum, clat, at(thud, 0.7)), P["tail"] + 0.15, 1.2)


OWN_ABILITIES["umbra"] = {"Q": (k_umbra_corona_snap, 0.5), "W": (k_umbra_totality, 1.2), "E": (k_umbra_eclipse_step, 0.6), "R": (k_umbra_full_eclipse, 2.0)}
OWN_ABILITIES["kessler"] = {"Q": (k_kessler_shrapnel, 0.8), "W": (k_kessler_debris_field, 0.9), "E": (k_kessler_clear_orbit, 0.7), "R": (k_kessler_syndrome, 1.2)}
OWN_ATTACK["umbra"] = a_umbra
OWN_ATTACK["kessler"] = a_kessler
OWN_DEATH["umbra"] = d_umbra
OWN_DEATH["kessler"] = d_kessler
# ---- Payload (Kestrel orbital spotter) and Drogue (Drifter drop-pod assassin)

def _whistle_thump(P, d=0.7, f0=2600, f1=500, boom=1.0):
    """An incoming round: a falling whistle, then a thump with a dirt spray."""
    w = osc(sweep(f0, f1, d * 0.6), shape="sine") * env(int(SR * d * 0.6), 0.05, 0.1, 0.6, 0.05) * 0.25
    thump = osc(sweep(140, 40, 0.35), shape="sine") * perc(int(SR * 0.35), decay=0.12) * boom
    dirt = bandpass(noise(0.3), 400, 3000) * perc(int(SR * 0.3), decay=0.08) * 0.5 * boom
    return mix(w, at(mix(thump, dirt), d * 0.6))


def k_payload_paint(P, d):  # Paint: a designator lock tone, a beam flick, a distant strike
    lock = osc(sweep(2200, 3300, 0.1), shape="sine") * env(int(SR * 0.1), 0.003, 0.04, 0.5, 0.03) * 0.5
    flick = bandpass(noise(0.05), 3000, 9000) * perc(int(SR * 0.05), decay=0.01) * 0.4
    return mix(lock, at(flick, 0.08), at(_whistle_thump(P, 0.6, boom=0.6), 0.25))


def k_payload_overwatch(P, d):  # Overwatch: the mast extends with a servo, uplink handshake beeps
    servo = V(P, sweep(300, 900, 0.3)) * env(int(SR * 0.3), 0.02, 0.1, 0.5, 0.1) * 0.25
    beep = lambda f: osc(np.full(int(SR * 0.07), f), shape="square", pw=0.4) * env(int(SR * 0.07), 0.002, 0.03, 0.6, 0.02) * 0.22
    return mix(servo, at(beep(1600.0), 0.28), at(beep(2400.0), 0.38), at(beep(3200.0), 0.48), at(beep(3200.0), 0.56))


def k_payload_evac(P, d):  # Evac: a boot skid into a dive roll, then a smoke canister pop and hiss
    skid = bandpass(noise(0.2), 600, sweep(4000, 1200, 0.2)) * env(int(SR * 0.2), 0.005, 0.1, 0.3, 0.08) * 0.5
    roll = k_dash(P, 0.3) * 0.7
    pop = mix(osc(sweep(500, 120, 0.08), shape="sine") * perc(int(SR * 0.08), decay=0.02) * 0.8,
              bandpass(noise(0.04), 1000, 5000) * perc(int(SR * 0.04), decay=0.008) * 0.5)
    hiss = bandpass(noise(0.6), 2500, 9000) * env(int(SR * 0.6), 0.03, 0.2, 0.4, 0.3) * 0.3
    return mix(skid, roll, at(pop, 0.05), at(hiss, 0.08))


def k_payload_danger_close(P, d):  # Danger Close: a rising charge hum, then a deep orbital crack
    w = 1.5
    hum = osc(sweep(80, 420, w), shape="saw") * env(int(SR * w), 0.2, 0.3, 0.8, 0.05) * 0.18
    hum = lp2(hum, sweep(400, 3500, w))
    tick = lambda: osc(np.full(int(SR * 0.04), 2800.0), shape="square", pw=0.3) * perc(int(SR * 0.04), decay=0.01) * 0.2
    ticks = mix(*[at(tick(), t) for t in (0.0, 0.5, 0.9, 1.15, 1.32, 1.43)])
    crack = mix(bandpass(noise(0.12), 2000, 12000) * perc(int(SR * 0.12), decay=0.02) * 0.9,
                osc(sweep(90, 28, 0.9), shape="sine") * perc(int(SR * 0.9), decay=0.35) * 1.0,
                bandpass(noise(0.8), 150, 1500) * perc(int(SR * 0.8), decay=0.3) * 0.6)
    return mix(hum, ticks, at(crack, w))


def a_payload(P):  # Payload's rifle: a sharp designator-rifle crack with a short lens whine
    crack = mix(bandpass(noise(0.08), 1500, 9000) * perc(int(SR * 0.08), decay=0.015) * 0.8,
                osc(sweep(260, 90, 0.1), shape="sine") * perc(int(SR * 0.1), decay=0.03) * 0.6)
    whine = osc(sweep(3400, 2600, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.05) * 0.12
    return space(mix(crack, whine), P["tail"], 0.8)


def p_payload_paint(P):  # Laser Designator: the 3rd attack paints a target, a laser chirp
    return space(m_designator(P, 1.0), 0.15, 0.6)


def p_payload_strike_small(P):  # Laser Designator strike: a short whistle-thump on the painted unit
    return space(_whistle_thump(P, 0.45, 3000, 800, 0.55), 0.2, 0.8)


def d_payload(P):  # Payload's death: the designator clatters down, the mast sparks and folds, the uplink drops out
    clatter = mix(*[at(bandpass(noise(0.05), 1200, 6000) * perc(int(SR * 0.05), decay=0.012) * 0.6, t) for t in (0.0, 0.11, 0.2)])
    spark = mix(*[at(bandpass(noise(0.02), 4000, 11000) * perc(int(SR * 0.02), decay=0.004) * 0.5, 0.3 + 0.05 * k) for k in range(5)])
    fold = V(P, sweep(700, 90, 0.6)) * env(int(SR * 0.6), 0.01, 0.3, 0.3, 0.2) * 0.3
    drop = osc(sweep(2400, 300, 0.5), shape="sine") * env(int(SR * 0.5), 0.005, 0.2, 0.4, 0.2) * 0.15
    return space(mix(clatter, at(spark, 0.0), at(fold, 0.35), at(drop, 0.7)), P["tail"] + 0.15, 1.2)


def k_drogue_pod_spike(P, d):  # Pod Spike: a pneumatic piston thunk, and a second hammer-blow
    def thunk(g):
        return mix(osc(sweep(220, 60, 0.15), shape="sine") * perc(int(SR * 0.15), decay=0.04) * g,
                   bandpass(noise(0.05), 800, 5000) * perc(int(SR * 0.05), decay=0.01) * 0.6 * g,
                   bandpass(noise(0.1), 3000, 9000) * env(int(SR * 0.1), 0.002, 0.04, 0.2, 0.04) * 0.25 * g)
    return mix(thunk(1.0), at(thunk(0.75), 0.16))


def k_drogue_radar_blackout(P, d):  # Radar Blackout: canisters pop, foil flutters, the radar hum cuts out
    pops = mix(*[at(mix(osc(sweep(600, 150, 0.06), shape="sine") * perc(int(SR * 0.06), decay=0.015) * 0.6,
                        bandpass(noise(0.03), 1500, 6000) * perc(int(SR * 0.03), decay=0.006) * 0.4), t) for t in (0.0, 0.06, 0.11)])
    flutter = bandpass(noise(0.7), 4000, 11000) * env(int(SR * 0.7), 0.05, 0.2, 0.5, 0.3) * (0.5 + 0.5 * np.sin(np.linspace(0, 60, int(SR * 0.7)))) * 0.3
    radar = osc(np.full(int(SR * 0.3), 1200.0), shape="sine") * env(int(SR * 0.3), 0.01, 0.0, 1.0, 0.01) * 0.12
    return mix(pops, at(flutter, 0.08), radar)


def k_drogue_ripcord(P, d):  # Ripcord: a cord snap, then a whoosh as he kicks off
    snap = mix(bandpass(noise(0.03), 2000, 10000) * perc(int(SR * 0.03), decay=0.005) * 0.9,
               osc(sweep(1400, 400, 0.05), shape="tri") * perc(int(SR * 0.05), decay=0.012) * 0.4)
    cloth = lp2(noise(0.15), 1200) * perc(int(SR * 0.15), decay=0.04) * 0.4
    return mix(snap, at(cloth, 0.03), at(k_dash(P, 0.32) * 0.8, 0.06))


def k_drogue_drop(P, d):  # Drop: a launch roar, a re-entry scream, then a heavy landing boom and chute pop
    roar = bandpass(noise(0.5), 80, 1500) * env(int(SR * 0.5), 0.01, 0.2, 0.5, 0.2) * 0.8
    scream = mix(bandpass(noise(0.75), sweep(4000, 900, 0.75), sweep(8000, 2500, 0.75)) * env(int(SR * 0.75), 0.15, 0.1, 0.8, 0.02) * 0.45,
                 osc(sweep(3000, 700, 0.75), shape="saw") * env(int(SR * 0.75), 0.2, 0.1, 0.6, 0.02) * 0.06)
    boom = mix(osc(sweep(110, 30, 1.0), shape="sine") * perc(int(SR * 1.0), decay=0.35) * 1.1,
               bandpass(noise(0.6), 100, 2500) * perc(int(SR * 0.6), decay=0.2) * 0.8)
    chute = lp2(noise(0.18), 1500) * env(int(SR * 0.18), 0.01, 0.06, 0.4, 0.08) * 0.5
    return mix(roar, at(scream, 0.4), at(boom, 1.25), at(chute, 1.4))


def a_drogue(P):  # Drogue's forearm-piton jab: a short pneumatic hiss and a dull metal hit
    hit = mix(osc(sweep(260, 90, 0.08), shape="sine") * perc(int(SR * 0.08), decay=0.025) * 0.7,
              bandpass(noise(0.04), 900, 5000) * perc(int(SR * 0.04), decay=0.008) * 0.5)
    hiss = bandpass(noise(0.06), 3000, 9000) * perc(int(SR * 0.06), decay=0.02) * 0.2
    return space(mix(hiss, at(hit, 0.02)), P["tail"], 0.7)


def p_drogue_passive(P):  # High Orbit ready: a soft altimeter double beep
    beep = lambda f: osc(np.full(int(SR * 0.08), f), shape="sine") * env(int(SR * 0.08), 0.004, 0.03, 0.6, 0.03) * 0.35
    return space(mix(beep(1320.0), at(beep(1760.0), 0.12)), 0.2, 0.6)


def d_drogue(P):  # Drogue's death: the harness vents smoke, the chute spills out over him
    vent = bandpass(noise(0.9), 1500, 7000) * env(int(SR * 0.9), 0.01, 0.3, 0.4, 0.4) * 0.4
    fall = V(P, sweep(300, 50, 0.6)) * env(int(SR * 0.6), 0.01, 0.3, 0.3, 0.2) * 0.3
    cloth = mix(*[at(lp2(noise(0.12), 1000) * perc(int(SR * 0.12), decay=0.04) * 0.4, 0.5 + 0.13 * k) for k in range(3)])
    thud = osc(sweep(120, 40, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.1) * 0.6
    return space(mix(vent, at(fall, 0.1), at(thud, 0.45), cloth), P["tail"] + 0.15, 1.2)


def _slice(g=1.0, f0=5200.0):
    """A wet knife slice: a bright swish with a short tearing edge."""
    swish = bandpass(noise(0.09), sweep(f0 * 0.5, f0, 0.09), sweep(f0, f0 * 1.8, 0.09)) * env(int(SR * 0.09), 0.004, 0.03, 0.4, 0.04) * 0.6
    tear = lp2(noise(0.05), 1800) * perc(int(SR * 0.05), decay=0.015) * 0.45
    return mix(swish, at(tear, 0.03)) * g


def _hatch(g=1.0, pitch=1.0):
    """A metal hatch slam: a low clang with a ringing edge."""
    clang = mix(osc(sweep(180 * pitch, 70 * pitch, 0.25), shape="sine") * perc(int(SR * 0.25), decay=0.08) * 0.9,
                osc(np.full(int(SR * 0.35), 610.0 * pitch), shape="tri") * perc(int(SR * 0.35), decay=0.12) * 0.18,
                bandpass(noise(0.06), 700, 4000) * perc(int(SR * 0.06), decay=0.015) * 0.6)
    return clang * g


def _crate(g=1.0):
    """A crate bursting open: a cracking crunch and splinters tumbling."""
    crack = mix(bandpass(noise(0.12), 400, 3500) * perc(int(SR * 0.12), decay=0.03) * 0.9,
                osc(sweep(200, 60, 0.18), shape="sine") * perc(int(SR * 0.18), decay=0.05) * 0.7)
    splinters = mix(*[at(bandpass(noise(0.02), 1500, 7000) * perc(int(SR * 0.02), decay=0.006) * 0.4, 0.06 + 0.035 * k + 0.011 * (k % 3)) for k in range(7)])
    return mix(crack, splinters) * g


def k_stowaway_gut_hook(P, d):  # Gut Hook: two quick wet slices
    return mix(_slice(1.0, 5200.0), at(_slice(0.9, 4300.0), 0.2))


def k_stowaway_stow(P, d):  # Stow: a quick dive whoosh, then a metal hatch slams shut
    dive = bandpass(noise(0.18), sweep(1200, 400, 0.18), sweep(5000, 2000, 0.18)) * env(int(SR * 0.18), 0.02, 0.06, 0.5, 0.06) * 0.4
    return space(mix(dive, at(_hatch(1.0), 0.16)), P["tail"] + 0.1, 0.9)


def k_stowaway_jump_ship(P, d):  # Jump Ship: the hatch bursts open and she whooshes out
    burst = mix(_hatch(0.7, 1.3), bandpass(noise(0.05), 2000, 9000) * perc(int(SR * 0.05), decay=0.01) * 0.5)
    return mix(burst, at(k_dash(P, 0.3) * 0.9, 0.05))


def k_stowaway_breakout(P, d):  # Breakout: a tracking beep lock, then a crate crash as she bursts out
    beeps = mix(*[at(osc(np.full(int(SR * 0.06), f), shape="sine") * env(int(SR * 0.06), 0.003, 0.02, 0.6, 0.02) * 0.3, t)
                  for f, t in ((1400.0, 0.0), (1400.0, 0.14), (2100.0, 0.28))])
    return space(mix(beeps, at(_crate(1.0), 0.45), at(k_dash(P, 0.25) * 0.6, 0.5)), P["tail"] + 0.15, 1.1)


def a_stowaway(P):  # Stowaway's knife slash: a light swish and a nick
    return space(_slice(0.75, 6000.0), P["tail"], 0.6)


def d_stowaway(P):  # Stowaway's death: she curls up, cloth rustles, the suit's lights click off one by one
    rustle = bandpass(noise(0.4), 1500, 6000) * env(int(SR * 0.4), 0.02, 0.15, 0.4, 0.2) * 0.3
    thud = osc(sweep(140, 50, 0.25), shape="sine") * perc(int(SR * 0.25), decay=0.08) * 0.5
    clicks = mix(*[at(osc(np.full(int(SR * 0.05), f), shape="sine") * env(int(SR * 0.05), 0.002, 0.02, 0.4, 0.02) * 0.2, 0.45 + 0.18 * k)
                   for k, f in enumerate((1800.0, 1300.0, 900.0))])
    return space(mix(rustle, at(thud, 0.2), clicks), P["tail"] + 0.2, 1.2)


def p_stowaway_passive(P):  # Free Ride: a soft heartbeat while she rides
    beat = lambda g: osc(sweep(70, 45, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.04) * g
    return space(mix(beat(0.6), at(beat(0.4), 0.22)), 0.15, 0.6)


def p_stowaway_exit(P):  # leaving a minion: a hatch pops open
    return space(_hatch(0.55, 1.5), 0.15, 0.6)


def p_stowaway_hop(P):  # hopping minion to minion: a soft scuttle and a lighter hatch
    scuttle = mix(*[at(bandpass(noise(0.03), 1000, 4000) * perc(int(SR * 0.03), decay=0.008) * 0.3, 0.04 * k) for k in range(4)])
    return space(mix(scuttle, at(_hatch(0.45, 1.2), 0.15)), 0.15, 0.6)


def p_stowaway_crit(P):  # Free Ride crit: a bright magenta zing on the hit
    zing = osc(sweep(2400, 4800, 0.12), shape="tri") * env(int(SR * 0.12), 0.003, 0.04, 0.4, 0.05) * 0.3
    return space(mix(_slice(0.8, 7000.0), at(zing, 0.01)), 0.15, 0.6)


def p_stowaway_mark(P):  # Breakout's mark: a short tracking chirp
    chirp = osc(sweep(1200, 2200, 0.1), shape="sine") * env(int(SR * 0.1), 0.004, 0.03, 0.5, 0.04) * 0.3
    return space(mix(chirp, at(chirp * 0.7, 0.13)), 0.15, 0.6)


def p_stowaway_burst(P):  # Breakout's burst: the crate crashes open
    return space(_crate(1.0), 0.25, 0.9)


OWN_ABILITIES["payload"] = {"Q": (k_payload_paint, 0.9), "W": (k_payload_overwatch, 0.65), "E": (k_payload_evac, 0.7), "R": (k_payload_danger_close, 2.4)}
OWN_ABILITIES["drogue"] = {"Q": (k_drogue_pod_spike, 0.4), "W": (k_drogue_radar_blackout, 0.8), "E": (k_drogue_ripcord, 0.45), "R": (k_drogue_drop, 2.4)}
OWN_ATTACK["payload"] = a_payload
OWN_ATTACK["drogue"] = a_drogue
OWN_DEATH["payload"] = d_payload
OWN_DEATH["drogue"] = d_drogue
OWN_ABILITIES["stowaway"] = {"Q": (k_stowaway_gut_hook, 0.4), "W": (k_stowaway_stow, 0.6), "E": (k_stowaway_jump_ship, 0.5), "R": (k_stowaway_breakout, 1.3)}
OWN_ATTACK["stowaway"] = a_stowaway
OWN_DEATH["stowaway"] = d_stowaway


def k_capcom_homing_beacon(P, d):  # Capcom E: three quickening sonar pings climbing to a lock tone
    pings = []
    for k, (t, f) in enumerate(((0.0, 880.0), (0.14, 1100.0), (0.24, 1320.0))):
        n = int(SR * 0.09)
        pings.append(at(osc(np.full(n, f * P["pitch"]), shape="sine") * perc(n, decay=0.035) * (0.45 + k * 0.08), t))
    n = int(SR * 0.32)
    lock = mix(osc(np.full(n, 1760.0 * P["pitch"]), shape="tri") * env(n, 0.01, 0.05, 0.5, 0.2) * 0.32,
               osc(np.full(n, 1765.0 * P["pitch"]), shape="sine") * env(n, 0.01, 0.05, 0.5, 0.2) * 0.2)
    sweep_dn = bandpass(noise(0.3), 1500, 4500) * env(int(SR * 0.3), 0.01, 0.06, 0.2, 0.18) * 0.1
    return mix(mix(*pings), at(lock, 0.34), at(sweep_dn, 0.34))


OWN_ABILITIES["capcom"] = {"E": (k_capcom_homing_beacon, 0.7)}


def ability(P, kind, ult=False, own=None):
    # "<kind>+dash": the ability also dashes the caster (Keel's Brace), so a
    # short dash whoosh leads into the kind's own sound.
    dash = kind.endswith("+dash")
    kind = kind.replace("+dash", "")
    fn, d = own if own else KINDS.get(kind, KINDS["skillshot"])
    if ult:
        d *= 1.4
    core = fn(P, d)
    if dash:
        core = mix(k_dash(P, 0.3) * 0.8, at(core, 0.18))
    motif = P["motif"](P, 1.5 if ult else 1.0) * P["mg"]
    parts = [core, at(motif, 0.02)]
    if ult:
        n = int(SR * 1.1)
        swell = osc(sweep(45 * P["pitch"] + 20, 90 * P["pitch"] + 40, 1.1), shape="sine") * env(n, 0.3, 0.4, 0.4, 0.3)
        pad = lp2(V(P, sweep(110, 220, 1.1)), sweep(300, 3000, 1.1)) * env(n, 0.4, 0.3, 0.4, 0.3) * 0.3
        parts += [swell * 0.8, pad, at(motif * 0.6, 0.35)]
    return space(mix(*parts), P["tail"] + (0.1 if ult else 0.0), 1.3 if ult else 1.0)


def attack(P, ranged):
    if ranged:
        d = 0.2
        core = V(P, sweep(1600, 500, d)) * perc(int(SR * d), decay=0.05)
    else:
        d = 0.18
        n = int(SR * d)
        core = mix(bandpass(noise(d), 800, sweep(2000, 6000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 2,
                   V(P, sweep(260, 140, d)) * perc(n, decay=0.06) * 0.4)
    m = P["motif"](P, 0.5)
    m = m[: int(SR * 0.16)] * perc(min(len(m), int(SR * 0.16)), decay=0.05)
    return space(mix(core, m * P["mg"] * 0.5), P["tail"] * 0.5)


def death(P):
    d = 1.3
    n = int(SR * d)
    fall = V(P, sweep(440, 55, d)) * env(n, 0.01, 0.6, 0.3, 0.5) * 0.6
    burst = lp2(noise(0.5), sweep(6000, 300, 0.5)) * perc(int(SR * 0.5), decay=0.12)
    m = P["motif"](P, 1.5) * P["mg"]
    return space(mix(fall, burst, at(m, 0.05), at(m * 0.4, 0.3)), P["tail"] + 0.15, 1.3)


# ------------------------------------------------------------------ passives
# Passives that fire with something to hear (the BETA reworks). Each is
# written to <id>_passive_<effect>.wav (or <id>_<name>.wav) and played by
# core/audio.gd play_passive / play_status. Kept short and a little under the
# ability casts, since some fire every few seconds.

def p_resonance(P):  # Chorus, Resonance: a consonant major chord bloom
    d = 0.5
    n = int(SR * d)
    chord = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([523, 659, 784]))
    chirp = P["motif"](P, 0.6)[: int(SR * 0.25)]
    return space(mix(chord * env(n, 0.02, 0.15, 0.35, 0.25) * 0.5, chirp * 0.5), P["tail"])


def p_dissonance(P):  # Chorus, Dissonance: a sour tritone cluster that buzzes
    d = 0.42
    n = int(SR * d)
    clash = sum(V(P, f, d) for f in (466, 659, 698))
    wob = 1 + 0.5 * np.sin(phase(np.full(n, 23.0)))
    crunch = crush(clash * wob, 5, 3) * perc(n, decay=0.14)
    sting = bandpass(noise(d), 2500, 7000) * perc(n, decay=0.05) * 0.4
    return space(mix(crunch * 0.4, sting), P["tail"] * 0.6)


def p_cleave(P):  # Ballast, Second Haul: a wide heavy swing, chains, a heal chime
    d = 0.45
    n = int(SR * d)
    swing = lp2(noise(d), sweep(300, 2500, d) * np.sin(np.linspace(0, np.pi, n)) + 200) * np.sin(np.linspace(0, np.pi, n)) ** 2
    thud = drive(osc(sweep(130, 50, 0.3), shape="sine"), 2) * perc(int(SR * 0.3), decay=0.08)
    chime = mix(*[at(V(P, f, 0.25) * perc(int(SR * 0.25), decay=0.1) * 0.3, 0.18 + i * 0.05) for i, f in enumerate([880, 1175])])
    return space(mix(swing * 0.9, at(thud, 0.12), at(P["motif"](P, 0.7) * 0.5, 0.1), chime), P["tail"])


def p_flock_pop(P):  # Corvid, Flock Mark pop: drones burst, scrap folds into a shield
    d = 0.5
    n = int(SR * d)
    pop = lp2(noise(0.2), sweep(8000, 600, 0.2)) * perc(int(SR * 0.2), decay=0.04)
    swarm = P["motif"](P, 0.8)[: int(SR * 0.3)] * 0.6
    shell = sum(V(P, f, d) * (0.7 ** i) for i, f in enumerate([392, 587])) * env(n, 0.1, 0.15, 0.3, 0.2) * 0.35
    return space(mix(pop, swarm, at(shell, 0.08)), P["tail"])


def p_reset(P):  # Corvid, Scatter reset: the drones chirp back into formation
    chirps = mix(*[at(V(P, f, 0.06) * perc(int(SR * 0.06), decay=0.02), i * 0.05) for i, f in enumerate([880, 1175, 1568])])
    return space(mix(chirps * 0.6, at(P["motif"](P, 0.5)[: int(SR * 0.2)] * 0.4, 0.05)), P["tail"])


def p_escort(P):  # Keel, Full Escort: a short horn hail and a speed lift
    d = 0.5
    n = int(SR * d)
    horn = P["motif"](P, 0.8)[: int(SR * 0.35)]
    lift = V(P, sweep(500, 1500, d)) * env(n, 0.02, 0.25, 0.2, 0.15) * 0.3
    return space(mix(horn * 0.8, at(lift, 0.08)), P["tail"])


def p_charge(P):  # Vigil, Fixation charge: glass crackles up the arm and rings
    d = 0.4
    n = int(SR * d)
    crackle = mix(*[at(bandpass(noise(0.015), 3000, 9000) * perc(int(SR * 0.015), decay=0.004) * (0.4 + k / 10), k * 0.03) for k in range(8)])
    ring = V(P, sweep(800, 1600, d)) * env(n, 0.15, 0.1, 0.3, 0.15) * 0.35
    return space(mix(crackle, ring), P["tail"])


def p_shatter(P):  # Vigil, the charged hit: a glass blade strike that shatters
    d = 0.45
    n = int(SR * d)
    strike = drive(osc(sweep(300, 90, 0.2), shape="sine"), 2) * perc(int(SR * 0.2), decay=0.05)
    shards = mix(*[at(V(P, f, 0.2) * perc(int(SR * 0.2), decay=0.05) * 0.25, 0.03 + i * 0.025) for i, f in enumerate([2093, 2794, 2349, 3136])])
    glass = bandpass(noise(d), 4000, 11000) * perc(n, decay=0.1) * 0.5
    return space(mix(strike, shards, glass), P["tail"])


def p_pollinate(P):  # Bloom, Pollinate: a soft pollen puff and a rising heal chime
    d = 0.5
    n = int(SR * d)
    puff = bandpass(noise(d), 1500, 6000) * env(n, 0.05, 0.15, 0.1, 0.2) * 0.3
    chime = mix(*[at(V(P, f, 0.3) * env(int(SR * 0.3), 0.01, 0.12, 0.2, 0.12) * 0.35, i * 0.06) for i, f in enumerate([659, 880, 1175])])
    return space(mix(puff, chime, at(P["motif"](P, 0.6)[: int(SR * 0.25)] * 0.4, 0.05)), P["tail"])


def p_chain_shock(P):  # Coil, Polarity at 5 stacks: a sharp electric zap and crackle
    d = 0.3
    n = int(SR * d)
    zap = crush(V(P, sweep(2400, 600, d)), 6, 2) * perc(n, decay=0.05) * 0.5
    crackle = mix(*[at(highpass(noise(0.015), 3000) * perc(int(SR * 0.015), decay=0.003) * (0.9 - k * 0.1), k * 0.03 + rng.random() * 0.01) for k in range(7)])
    return space(mix(zap, crackle * 0.7, at(P["motif"](P, 0.5)[: int(SR * 0.15)] * 0.4, 0.02)), P["tail"] * 0.5)


def p_shell_burst(P):  # Monolith, Mass Shell running out: plates crack and blow outward
    d = 0.45
    n = int(SR * d)
    boom = drive(osc(sweep(110 * P["pitch"] * 2, 40, d), shape="sine"), 2.5) * perc(n, decay=0.18)
    shards = mix(*[at(bandpass(noise(0.05), 2500, 7000) * perc(int(SR * 0.05), decay=0.012) * (0.8 - k * 0.08), k * 0.025 + rng.random() * 0.01) for k in range(8)])
    hexring = fm(np.full(n, 330.0), 2.0, 1.5) * perc(n, decay=0.2) * 0.2
    return space(mix(boom, shards * 0.6, hexring), P["tail"] * 0.6)


def p_coma(P):  # Comet, Coma ready: frost crystallizing with a bright chime
    crys = mix(*[at(osc(f, 0.12, shape="tri") * perc(int(SR * 0.12), decay=0.04) * 0.3, i * 0.04) for i, f in enumerate([2093, 2637, 3136, 4186])])
    return space(mix(crys, bandpass(noise(0.3), 4000, 10000) * env(int(SR * 0.3), 0.1, 0.1, 0.2, 0.1) * 0.2), P["tail"])


def p_flux_pop(P):  # Magnetar, Flux at full stacks: a magnetic yank and a heavy snap
    d = 0.4
    n = int(SR * d)
    yank = lp2(noise(d), sweep(5000, 400, d)) * perc(n, decay=0.1) * 0.6
    snap = drive(osc(sweep(300, 80, 0.2), shape="sine"), 2) * perc(int(SR * 0.2), decay=0.05)
    return space(mix(yank, snap, P["motif"](P, 0.6)[: int(SR * 0.25)] * 0.4), P["tail"] * 0.6)
def p_parry(P):  # Equinox, Parry blocks a hit: a bright blade clang and a ring-out
    d = 0.45
    n = int(SR * d)
    clang = mix(*[V(P, f, d) * perc(n, decay=0.12) * (0.4 - i * 0.1) for i, f in enumerate([1568, 2349, 3136])])
    hit = bandpass(noise(0.05), 2000, 8000) * perc(int(SR * 0.05), decay=0.01) * 0.8
    return space(mix(hit, clang), P["tail"])


def p_land(P):  # Parsec, Parsec Jump landing: a crater crash and debris
    d = 0.6
    n = int(SR * d)
    boom = drive(osc(sweep(100, 25, d), shape="sine"), 4) * perc(n, decay=0.22)
    debris = mix(*[at(lp2(noise(0.05), 3000) * perc(int(SR * 0.05), decay=0.015) * (0.6 - k * 0.06), 0.08 + k * 0.04) for k in range(7)])
    return space(mix(boom, debris, P["motif"](P, 1.0)[: int(SR * 0.3)] * 0.4), P["tail"] * 0.6)


def p_dash_guard(P):  # Parsec, Momentum Guard: shield plates lock after a dash
    d = 0.35
    n = int(SR * d)
    lock = drive(osc(sweep(300, 180, 0.1), shape="square", pw=0.3), 2) * perc(int(SR * 0.1), decay=0.025) * 0.4
    hum = V(P, np.full(n, 220.0)) * env(n, 0.02, 0.1, 0.4, 0.15) * 0.25
    return space(mix(lock, at(hum, 0.04)), P["tail"] * 0.5)
def p_mark_detonate(P):  # Sable, Mark at three: a sharp triple blade ring
    return space(mix(*[at(fm(np.full(int(SR * 0.2), f), 1.41, 0.9) * perc(int(SR * 0.2), decay=0.05) * 0.35, t)
                       for f, t in [(1800, 0.0), (2400, 0.04), (3200, 0.08)]]), P["tail"] * 0.5)


def p_repel(P):  # Ferrite, Polarity Shield repel: a magnetic snap and a push
    snap = fm(np.full(int(SR * 0.18), 300.0), 3.0, 2.0) * perc(int(SR * 0.18), decay=0.04) * 0.5
    push = lp2(noise(0.25), sweep(3000, 500, 0.25)) * perc(int(SR * 0.25), decay=0.08) * 0.4
    return space(mix(snap, push), P["tail"] * 0.5)


def p_image(P):  # Redshift, Lag: a faint doppler ghost left behind
    return space(m_doppler(P, 1.0) * 0.6, P["tail"] * 0.6)


def p_image_swap(P):  # Redshift, Recall Image: two blinks folding into one
    return space(mix(k_blink(P, 0.3) * 0.6, at(osc(sweep(500, 1500, 0.15), shape="sine") * perc(int(SR * 0.15), decay=0.05) * 0.3, 0.08)), P["tail"] * 0.5)


def p_image_pop(P):  # Redshift, an afterimage struck: glassy light breaking
    return space(mix(*[at(bandpass(noise(0.04), 4000, 9000) * perc(int(SR * 0.04), decay=0.01) * 0.5, k * 0.02) for k in range(5)]), P["tail"] * 0.4)


def p_belt_break(P):  # Oort, a shard stops a shot: a sharp ice crack and a falling tinkle
    crack = crush(highpass(noise(0.08), 3000), 6, 2) * perc(int(SR * 0.08), decay=0.015)
    tinkle = mix(*[at(fm(f, 3.5, 1.0, 0.15) * perc(int(SR * 0.15), decay=0.05) * (0.6 - k * 0.1), 0.03 + k * 0.05)
                   for k, f in enumerate((3000, 2600, 2200, 1900))])
    return space(mix(crack, tinkle * 0.5), P["tail"] * 0.5)


def p_belt_lend(P):  # Oort, Lend Belt landing: shards settle round an ally
    return space(mix(*[at(fm(f, 2.0, 0.8, 0.3) * perc(int(SR * 0.3), decay=0.1) * 0.4, k * 0.06) for k, f in enumerate((1320, 1650, 1980))]), P["tail"])


def p_belt_grow(P):  # Oort, Heliopause opening: a deep ice bloom
    d = 0.6
    n = int(SR * d)
    return space(mix(V(P, sweep(60, 120, d)) * env(n, 0.1, 0.2, 0.4, 0.2) * 0.5, m_icebelt(P, 1.0) * 0.7), P["tail"] + 0.1)


def p_pressure(P):  # Gyre, Pressure Front: a sudden gust that drags at a diver
    d = 0.3
    n = int(SR * d)
    gust = bandpass(noise(d), sweep(2500, 600, d), sweep(5000, 1500, d)) * env(n, 0.01, 0.08, 0.3, 0.15)
    return space(gust * 0.6, P["tail"] * 0.5)


def p_double_shot(P):  # Beepis, Courier's Rhythm second shot: a quick follow-up rail tick
    d = 0.22
    n = int(SR * d)
    tick = osc(sweep(3200, 1400, 0.05), shape="square", pw=0.3) * perc(int(SR * 0.05), decay=0.015) * 0.5
    zip_ = V(P, sweep(2200, 700, 0.12)) * perc(int(SR * 0.12), decay=0.035) * 0.45
    return space(mix(lp2(tick, 7000), at(zip_, 0.01)), P["tail"] * 0.4)


def p_rhythm_armed(P):  # Beepis, Courier's Rhythm charged after a cast: a two-note ready chirp
    d = 0.2
    notes = mix(*[at(osc(np.full(int(SR * 0.06), f), shape="square", pw=0.45) * perc(int(SR * 0.06), decay=0.03) * 0.3, t)
                  for f, t in [(1568, 0.0), (2349, 0.06)]])
    return space(lp2(notes, 6000), P["tail"] * 0.3)


def p_prefire(P):  # Tachyon, Pre-fire: a double click and an instant crack
    d = 0.25
    clicks = mix(*[at(bandpass(noise(0.01), 3000, 9000) * perc(int(SR * 0.01), decay=0.003), t) for t in (0.0, 0.03)])
    crack = V(P, sweep(2400, 900, 0.12)) * perc(int(SR * 0.12), decay=0.03) * 0.5
    return space(mix(clicks, at(crack, 0.05)), P["tail"] * 0.5)


def p_core_full(P):  # Quasar, Feed full: the core throb locks onto a bright held tone
    d = 0.45
    n = int(SR * d)
    rise = fm(sweep(440, 880, d), 2.0, 1.5) * env(n, 0.05, 0.1, 0.6, 0.2) * 0.35
    return space(mix(rise, m_quasar(P, 1.0) * 0.6), P["tail"] * 0.6)


def p_core_spent(P):  # Quasar, a fed cast: the stored charge dumps out
    d = 0.35
    n = int(SR * d)
    dump = fm(sweep(880, 220, d), 2.0, 2.0) * perc(n, decay=0.12) * 0.4
    return space(mix(dump, bandpass(noise(d), 2000, 8000) * perc(n, decay=0.08) * 0.3), P["tail"] * 0.6)


def p_day(P):  # Solstice turning to Day: a rising warm bell
    d = 0.4
    return space(fm(sweep(880, 1320, d), 2.0, 1.0) * perc(int(SR * d), decay=0.15) * 0.4, P["tail"])


def p_night(P):  # Solstice turning to Night: a falling cool tone
    d = 0.45
    return space(osc(sweep(440, 294, d), shape="sine") * perc(int(SR * d), decay=0.2) * 0.45, P["tail"])


def p_dual(P):  # Solstice, both at once
    return space(mix(p_day(P), p_night(P)) * 0.8, P["tail"])


def p_mirror_bounce(P):  # Photon, Reflection: a quick glass ricochet ping
    d = 0.22
    n = int(SR * d)
    ping = fm(np.full(n, 2349.0), 2.0, 1.0 * perc(n, decay=0.03)) * perc(n, decay=0.05) * 0.4
    flick = V(P, sweep(1800, 2600, 0.08)) * perc(int(SR * 0.08), decay=0.02) * 0.3
    return space(mix(flick, at(ping, 0.03)), P["tail"] * 0.5)


def p_reflect(P):  # Albedo, Albedo: energy glancing off polished plate
    d = 0.3
    n = int(SR * d)
    glance = fm(sweep(900, 1200, d), 2.76, 1.5 * perc(n, decay=0.05)) * perc(n, decay=0.1) * 0.35
    zip_ = highpass(noise(0.1), 5000) * perc(int(SR * 0.1), decay=0.03) * 0.25
    return space(mix(glance, zip_), P["tail"] * 0.5)


def p_lethal_decoy(P):  # Mirage, Shimmer: a gasp of heat haze as an ally vanishes
    d = 0.6
    n = int(SR * d)
    whoosh = bandpass(noise(d), 1500, sweep(8000, 2000, d)) * env(n, 0.01, 0.2, 0.2, 0.3) * 0.4
    shimmer = mix(*[at(V(P, f, 0.35) * env(int(SR * 0.35), 0.01, 0.15, 0.2, 0.15) * 0.3, i * 0.05) for i, f in enumerate([1175, 988, 784])])
    return space(mix(whoosh, shimmer, at(P["motif"](P, 0.8) * 0.4, 0.1)), P["tail"])


def p_route_toll(P):  # Meridian, Toll: a dry survey-tick, a meter clicking over
    d = 0.22
    n = int(SR * d)
    tick = V(P, 1760, d) * perc(n, decay=0.03) * 0.3
    click = bandpass(noise(0.05), 3000, 7000) * perc(int(SR * 0.05), decay=0.01) * 0.3
    low = osc(sweep(520, 440, d), shape="sine") * perc(n, decay=0.06) * 0.2
    return space(mix(click, tick, at(low, 0.02)), P["tail"] * 0.4)


def p_decoy_feedback(P):  # Mirage, Feedback: the false image snapping back at its attacker
    d = 0.3
    n = int(SR * d)
    snap = fm(sweep(1400, 700, d), 1.5, 2.0 * perc(n, decay=0.04)) * perc(n, decay=0.08) * 0.32
    haze = bandpass(noise(d), 2000, sweep(7000, 3000, d)) * env(n, 0.005, 0.08, 0.2, 0.15) * 0.25
    return space(mix(snap, haze), P["tail"] * 0.5)


# ---- Monolith rework (Gravity Hook throw/latch/lunge, Event Horizon, Grav
# Well hum, Mass Shell speed). Written with the passive sounds; the
# horizon ticks are quiet on purpose (see QUIET).
def p_hook_latch(P):  # Monolith, Gravity Hook landing: a magnetic clamp bites on
    d = 0.45
    n = int(SR * d)
    thump = drive(osc(sweep(130, 42, d), shape="sine"), 3) * perc(n, decay=0.12)
    clang = fm(np.full(n, 410.0), 1.41, 3.0 * perc(n, decay=0.04)) * perc(n, decay=0.16) * 0.4
    ratchet = mix(*[at(bandpass(noise(0.018), 2500, 7000) * perc(int(SR * 0.018), decay=0.004) * (0.8 - k * 0.15), 0.05 + k * 0.03) for k in range(4)])
    snap = highpass(noise(0.04), 3000) * perc(int(SR * 0.04), decay=0.006) * 0.6
    return space(mix(snap, thump, clang, ratchet * 0.5, at(P["motif"](P, 0.6)[: int(SR * 0.3)] * 0.35, 0.02)), P["tail"] * 0.6)


def p_lunge(P):  # Monolith, Gravity Hook lunge: dragged down the tether into the target
    d = 0.55
    n = int(SR * d)
    rush = lp2(noise(d), sweep(300, 4200, d)) * np.linspace(0, 1, n) ** 1.6 * 0.9
    drag = V(P, sweep(70, 260, d)) * env(n, 0.03, d * 0.6, 0.6, 0.08) * 0.4
    tether = fm(sweep(180, 520, d), 2.0, 1.2) * env(n, 0.05, d * 0.6, 0.4, 0.1) * 0.15
    arrive = drive(osc(sweep(110, 40, 0.25), shape="sine"), 2.5) * perc(int(SR * 0.25), decay=0.07)
    return space(mix(rush, drag, tether, at(arrive, d - 0.06)), P["tail"] * 0.5)


def _horizon_tick(step):
    def fn(P):  # Monolith, Event Horizon stack: a soft gravity pulse, higher per step
        d = 0.22
        n = int(SR * d)
        f = [196.0, 233.1, 277.2, 329.6][step]
        pulse = osc(sweep(f * 0.5, f * 0.35, d), shape="sine") * perc(n, decay=0.07) * 0.8
        ping = fm(np.full(n, f * 2), 1.5, 1.0 + 0.4 * step) * perc(n, decay=0.05 + 0.01 * step) * 0.3
        return space(mix(pulse, ping), P["tail"] * 0.4)
    return fn


def p_well_hum(P):  # Monolith, Grav Well lingering 1.5 s: a low warped drone that holds, then lets go
    d = 1.5
    n = int(SR * d)
    wob = 1 + 0.5 * np.sin(phase(np.full(n, 3.0)))
    sub = (osc(41 * (1 + 0.01 * np.sin(phase(np.full(n, 0.7)))), shape="sine") + 0.45 * osc(np.full(n, 82.0), shape="sine")) * 0.7
    drone = lp2(V(P, 110, d) + V(P, 110.8, d), 300 + 400 * wob) * 0.4
    swirl = bandpass(noise(d), 200, 1400) * (0.5 + 0.5 * np.sin(phase(np.full(n, 2.0)))) * 0.18
    e = env(n, 0.08, 0.2, 0.85, 0.25)
    return drive(mix(sub, drone, swirl) * e, 1.5)


def p_shell_speed(P):  # Monolith, Mass Shell speed: a heavy body lurching forward, a rising airy whoosh
    d = 0.6
    n = int(SR * d)
    bell = np.sin(np.linspace(0, np.pi, n)) ** 1.4
    whoosh = lp2(noise(d), sweep(500, 6000, d) * bell + 300) * bell * 1.1
    thrust = V(P, sweep(80, 300, d)) * env(n, 0.02, d * 0.5, 0.3, d * 0.3) * 0.4
    push = drive(osc(sweep(90, 50, 0.15), shape="sine"), 2) * perc(int(SR * 0.15), decay=0.05) * 0.5
    return space(mix(push, whoosh, thrust), P["tail"] * 0.5)


def p_molten_seam(P):  # Shear, Molten Breach's seam: molten metal hissing and popping as it cools
    d = 2.2
    n = int(SR * d)
    x = np.linspace(0.0, 1.0, n, endpoint=False)
    hiss = bandpass(noise(d), 3000, 9000) * (0.6 + 0.4 * np.sin(phase(np.full(n, 6.0))) ** 2)
    hiss *= env(n, 0.03, 0.3, 0.6, 0.9) * 0.45
    roar = lp2(noise(d), 500) * env(n, 0.02, 0.4, 0.4, 0.8) * 0.5
    pops = np.zeros(n)
    t = 0.02
    k = int(SR * 0.03)
    while t < d - 0.05:
        i = int(t * SR)
        pop = bandpass(noise(0.03), 1500, 7000) * perc(k, decay=0.006)
        pops[i:i + k] += pop[: n - i] * (1.0 - 0.6 * t / d)
        t += 0.05 + rng.uniform(0.0, 0.12) + 0.08 * t / d
    tone = fm(np.full(n, 70.0), 1.33, 0.8) * env(n, 0.02, 0.3, 0.3, 0.6) * 0.2
    return space(mix(hiss, roar, pops * 0.6, tone) * np.clip((1.0 - x) * 4.0, 0.0, 1.0), P["tail"])


def p_molten_heal(P):  # Shear, Molten Edge heal: a short quench hiss and a warm rising glint (every ability hit, so small)
    d = 0.32
    n = int(SR * d)
    quench = bandpass(noise(d), 3500, 9000) * env(n, 0.004, 0.08, 0.2, 0.12) * 0.35
    glint = mix(osc(sweep(660, 990, d), shape="sine"), osc(sweep(990, 1485, d), shape="sine") * 0.4) * env(n, 0.01, 0.1, 0.3, 0.15) * 0.4
    body = fm(sweep(330, 440, d), 1.33, 0.6) * env(n, 0.01, 0.12, 0.2, 0.1) * 0.25
    return space(mix(quench, glint, body), P["tail"] * 0.6)


def p_torch_heal(P):  # Shear, Cutting Torch Dash pass heal: a torch flare catching and a bright two-note heal chime
    d = 0.45
    n = int(SR * d)
    flare = lp2(noise(d), sweep(1500, 6000, d)) * env(n, 0.005, 0.12, 0.2, 0.2) * 0.4
    m = int(SR * 0.3)
    c1 = osc(np.full(m, 784.0), shape="sine") * perc(m, decay=0.12) * 0.35
    c2 = osc(np.full(m, 1175.0), shape="sine") * perc(m, decay=0.14) * 0.3
    shimmer = fm(np.full(n, 1568.0), 1.33, 0.8) * env(n, 0.03, 0.1, 0.2, 0.2) * 0.1
    return space(mix(flare, c1, at(c2, 0.07), shimmer), P["tail"])


def p_cut_stun(P):  # Shear, Finishing Cut stun: a heavy metal clang and a molten hiss
    d = 0.5
    n = int(SR * d)
    clang = mix(*[fm(np.full(n, f), 1.41, 2.5) * perc(n, decay=0.09 + 0.03 * k) * (0.35 - 0.08 * k) for k, f in enumerate([523.0, 790.0, 1240.0])])
    thud = drive(osc(sweep(160, 60, 0.2), shape="sine"), 2.5) * perc(int(SR * 0.2), decay=0.05) * 0.6
    hiss = bandpass(noise(d), 4000, 10000) * env(n, 0.01, 0.1, 0.3, 0.25) * 0.25
    return space(mix(clang, thud, hiss), P["tail"])


def p_breach_surge(P):  # Shear, Breach Surge stack: a molten whoosh rising into a bright, driven saw-motor swell
    d = 0.7
    n = int(SR * d)
    x = np.linspace(0.0, 1.0, n, endpoint=False)
    rise = lp2(noise(d), sweep(400, 6000, d)) * env(n, 0.05, 0.3, 0.4, 0.25) * 0.4
    f = 120.0 * (2.5 ** x)
    motor = drive(lp2(osc(f, shape="saw") + osc(f * 1.5, shape="saw") * 0.5, 2500), 2.0) * env(n, 0.08, 0.3, 0.4, 0.25) * 0.3
    glint = fm(sweep(880, 1320, d), 1.33, 1.0) * env(n, 0.2, 0.2, 0.3, 0.2) * 0.15
    return space(mix(rise, motor, glint), P["tail"])


def k_null_event_void(P, d):  # Null, Event Void opener: space rips open (reversed suck), a low drop, a dash whoosh into the tear
    n = int(SR * d)
    suck = lp2(noise(d), sweep(400, 7000, d)) * np.linspace(0, 1, n) ** 2.5 * 0.5
    rip = bandpass(noise(0.18), 1500, 8000) * perc(int(SR * 0.18), decay=0.05) * 0.5
    drop = drive(osc(sweep(140, 38, 0.5), shape="sine"), 2.2) * perc(int(SR * 0.5), decay=0.16) * 0.7
    tone = V(P, sweep(220, 70, 0.45)) * env(int(SR * 0.45), 0.005, 0.15, 0.3, 0.2) * 0.3
    return mix(suck, at(mix(rip, drop, tone), d * 0.85))


def p_null_r_recast(P):  # Null, Event Void recast: a tighter tear, a shorter suck and a void snap
    d = 0.22
    n = int(SR * d)
    suck = lp2(noise(d), sweep(600, 8000, d)) * np.linspace(0, 1, n) ** 2 * 0.45
    snap = mix(bandpass(noise(0.08), 2500, 9000) * perc(int(SR * 0.08), decay=0.02) * 0.6,
               fm(sweep(900, 300, 0.2), 0.71, 2.5) * perc(int(SR * 0.2), decay=0.06) * 0.35)
    thump = drive(osc(sweep(120, 45, 0.3), shape="sine"), 2) * perc(int(SR * 0.3), decay=0.09) * 0.6
    return space(mix(suck, at(mix(snap, thump), d * 0.9)), P["tail"] * 0.8, 0.9)


def p_null_r_quick(P):  # Null, Quick Collapse recast: the same tear, white-hot: a searing sizzle and a bright crack
    d = 0.18
    n = int(SR * d)
    suck = lp2(noise(d), sweep(1200, 10000, d)) * np.linspace(0, 1, n) ** 2 * 0.4
    crack = mix(highpass(noise(0.1), 4000) * perc(int(SR * 0.1), decay=0.025) * 0.7,
                fm(sweep(1800, 600, 0.15), 1.41, 3.0) * perc(int(SR * 0.15), decay=0.05) * 0.35)
    sizzle = crush(bandpass(noise(0.35), 3000, 11000), 5, 3) * env(int(SR * 0.35), 0.005, 0.1, 0.3, 0.2) * 0.25
    thump = drive(osc(sweep(150, 55, 0.25), shape="sine"), 2.5) * perc(int(SR * 0.25), decay=0.08) * 0.55
    return space(mix(suck, at(mix(crack, sizzle, thump), d * 0.9)), P["tail"] * 0.7, 0.9)


def p_null_r_final(P):  # Null, Event Void's last charge: the horizon slams shut, everything sucked in, then a deep boom rolls out
    d = 0.3
    n = int(SR * d)
    inhale = lp2(noise(d), sweep(8000, 300, d)) * np.linspace(1, 0.2, n) * 0.4
    shut = drive(osc(sweep(70, 24, 1.1), shape="sine"), 3) * perc(int(SR * 1.1), decay=0.35) * 0.9
    roll = lp2(noise(0.9), sweep(2500, 120, 0.9)) * perc(int(SR * 0.9), decay=0.25) * 0.5
    ring = V(P, sweep(110, 55, 0.9)) * env(int(SR * 0.9), 0.01, 0.3, 0.3, 0.4) * 0.25
    return space(mix(inhale, at(mix(shut, roll, ring), d * 0.8)), P["tail"] + 0.2, 1.4)


OWN_ABILITIES["null"] = {"R": (k_null_event_void, 0.4)}


# Sounds written at a lower peak than the rest (so they sit under combat).
QUIET = {"umbra_passive": 0.55,  # repeats while the shield builds
         "monolith_horizon_tick_1": 0.32, "monolith_horizon_tick_2": 0.35,
         "monolith_horizon_tick_3": 0.38, "monolith_horizon_tick_4": 0.42,
         "monolith_q_hum": 0.42, "beepis_passive_double_shot": 0.4, "shear_r_trail": 0.5,
         "shear_passive_molten_heal": 0.45, "shear_e_heal": 0.6, "shear_w_stun": 0.75,
         "shear_r_breach_surge": 0.7, "strafe_passive_tally": 0.5, "strafe_passive_true_shot": 0.7,
         "bivouac_passive_off": 0.6, "bivouac_r_deflate": 0.7,
         "epoch_tick": 0.3, "epoch_tick_fast": 0.36, "epoch_passive_clock": 0.6, "epoch_w_land": 0.7,
         "zerus_passive_residue": 0.3, "zerus_passive_residue_full": 0.6,
         "zerus_passive_crystallize": 0.75}


def p_static_crack(P):
    d = 0.12
    return crush(bandpass(noise(d), *P["band"]), 4, 4) * perc(int(SR * d), decay=0.022)


PASSIVES = {
    "umbra": {"passive": p_umbra_passive},
    "kessler": {"passive": p_kessler_passive},
    # Not passives: Event Void's recast, Quick Collapse and last-charge
    # sounds (core/audio.gd _play_null_r), written with the passive sounds
    # so SLOTS=passive regenerates them.
    "null": {"r_recast": p_null_r_recast, "r_quick": p_null_r_quick, "r_final": p_null_r_final},
    "hush": {"e_hit": p_static_crack},
    "shear": {"r_trail": p_molten_seam, "passive_molten_heal": p_molten_heal, "e_heal": p_torch_heal, "w_stun": p_cut_stun, "r_breach_surge": p_breach_surge},
    "lagrange": {"land": p_orbit_land},
    # Second Wind plays through play_passive's champions/<id>_passive fallback.
    "summit": {"r_land": p_peak_land, "passive": p_second_wind},
    "equinox": {"parry": p_parry},
    "parsec": {"land": p_land, "passive_dash_guard": p_dash_guard},
    "vigil": {"passive_spellblade": p_charge, "passive_spellblade_hit": p_shatter},
    "bloom": {"passive_heal_near_target": p_pollinate},
    "coil": {"passive_chain_shock": p_chain_shock},
    # Not a passive: Mass Shell's burst (champions/monolith_w_burst), written
    # with the passive sounds so SLOTS=passive regenerates it.
    "monolith": {"w_burst": p_shell_burst, "e_hit": p_hook_latch, "e_lunge": p_lunge,
                 "horizon_tick_1": _horizon_tick(0), "horizon_tick_2": _horizon_tick(1),
                 "horizon_tick_3": _horizon_tick(2), "horizon_tick_4": _horizon_tick(3),
                 "q_hum": p_well_hum, "w_speed": p_shell_speed},
    "chorus": {"passive_shield_allies": p_resonance, "passive_damage_enemies": p_dissonance},
    "ballast": {"passive_cleave_heal": p_cleave},
    "corvid": {"passive_flock_pop": p_flock_pop, "reset": p_reset},
    "keel": {"passive_escort_aura": p_escort},
    "comet": {"passive_coma_ready": p_coma},
    "magnetar": {"passive_flux_pop": p_flux_pop},
    # Not passives: the sound of someone opening one of Capcom's crates
    # (champions/capcom_pickup, core/audio.gd play_pickup).
    "capcom": {"pickup": p_crate_open},
    "accretor": {"passive_accrete": p_debris_lock, "passive_accrete_drop": p_debris_drop},
    "oort": {"passive_belt_break": p_belt_break, "passive_belt_lend": p_belt_lend, "passive_belt_grow": p_belt_grow},
    "gyre": {"passive_slow_target": p_pressure},
    "photon": {"passive_mirror_bounce": p_mirror_bounce},
    "albedo": {"passive_reflect_damage": p_reflect},
    "mirage": {"passive_lethal_decoy": p_lethal_decoy, "passive_decoy_feedback": p_decoy_feedback},
    "meridian": {"passive_route_toll": p_route_toll},
    "tachyon": {"passive_prefire": p_prefire},
    "beepis": {"passive_double_shot": p_rhythm_armed, "passive_double_shot_fire": p_double_shot},
    "quasar": {"passive_core_full": p_core_full, "passive_core_spent": p_core_spent},
    "solstice": {"passive_day": p_day, "passive_night": p_night, "passive_dual": p_dual},
    "sable": {"passive_detonate": p_mark_detonate},
    "ferrite": {"passive_repel": p_repel},
    "epoch": {"tick": p_epoch_tick, "tick_fast": p_epoch_tick_fast,
              # Played by the generic play_passive hooks ({"effect": "clock"/"strike"}).
              "passive_clock": p_epoch_q_hit, "passive_strike": _epoch_strike(2),
              # Optional: per-chime strikes (n = 1..4), Midnight's own toll per clock,
              # and Wind Up's landing on its own.
              "passive_strike_1": _epoch_strike(1), "passive_strike_2": _epoch_strike(2),
              "passive_strike_3": _epoch_strike(3), "passive_strike_4": _epoch_strike(4),
              "r_strike": p_epoch_r_strike, "w_land": p_epoch_wind_land},
    "redshift": {"passive_afterimage": p_image, "passive_image_swap": p_image_swap, "passive_image_pop": p_image_pop},
    # Strafe's attack alternates guns: <id>_attack is the Right gun (lower),
    # attack_left the Left gun (higher), attack_both both at once (the shot
    # after Slide Step and every shot in Overclock).
    "payload": {"passive_paint": p_payload_paint, "passive_strike": p_payload_strike_small},
    "drogue": {"passive_ready": p_drogue_passive},
    "stowaway": {"passive": p_stowaway_passive, "passive_exit": p_stowaway_exit, "passive_hop": p_stowaway_hop,
                 "passive_crit": p_stowaway_crit, "passive_mark": p_stowaway_mark, "passive_burst": p_stowaway_burst},
    "strafe": {"attack_left": a_strafe_left, "attack_both": a_strafe_both,
               "passive_tally": p_tally, "passive_true_shot": p_true_shot},
}


# ------------------------------------------------------------------ Bivouac
# Bivouac (Home faction): a padded, inflatable field shelter. Warm, rubbery
# and airy rather than metallic: soft thumps, air hiss, velcro, canvas. Every
# slot is bespoke (BESPOKE below), so no kit data is read and nothing is
# layered from the generic recipes.

def _air(d, lo=1500, hi=7000):
    """Breathy air: band-limited noise."""
    return bandpass(noise(d), lo, hi)


def _thump(f0, f1, d, decay, amt=2.0):
    """A soft, padded body thump (sine sweep, gently driven)."""
    return drive(osc(sweep(f0, f1, d), shape="sine"), amt) * perc(int(SR * d), decay=decay)


def _creak(d, f=150.0, rate=38.0):
    """A rubbery suit creak: a slow buzzy stick-slip on a low tone."""
    n = int(SR * d)
    wob = f * (1 + 0.12 * np.sin(np.linspace(0, 5 * np.pi, n)))
    pulses = (0.5 + 0.5 * np.sin(phase(np.full(n, rate)))) ** 4
    body = bandpass(osc(wob, shape="saw"), 250, 1600) * pulses
    return body * env(n, 0.03, 0.1, 0.6, 0.06)


def _canvas(d, taut=True):
    """Canvas: a flap of mid noise, ending taut (a tight low pop) or slack."""
    n = int(SR * d)
    flap_gate = 0.55 + 0.45 * np.sin(phase(sweep(9, 22, d, "lin") if taut else sweep(14, 5, d, "lin")))
    flap = bandpass(noise(d), 400, 2500) * flap_gate * env(n, 0.02, 0.2, 0.5, 0.15)
    return flap


def _velcro(d):
    """A velcro rip: dense random micro-clicks through a bright band."""
    n = int(SR * d)
    r = np.random.default_rng(23)
    clicks = np.zeros(n)
    k = int(n * 0.12)
    idx = r.choice(n, k, replace=False)
    clicks[idx] = r.uniform(-1, 1, k)
    rasp = bandpass(clicks + noise(d) * 0.25, 1000, 5000)
    return rasp * env(n, 0.005, 0.05, 0.85, 0.04)


def b_attack(P):  # rubber-mallet thump with a suit creak
    d = 0.3
    n = int(SR * d)
    body = _thump(190, 70, d, 0.05, 2.5) * 0.9
    slap = lp2(noise(0.03), 1800) * perc(int(SR * 0.03), decay=0.006) * 0.6
    boing = osc(sweep(260, 210, d), shape="sine") * perc(n, decay=0.09) * 0.25
    creak = _creak(0.18, 170, 44) * 0.35
    return space(mix(body, slap, boing, at(creak, 0.07)), P["tail"] * 0.4)


def b_q(P):  # pressurised spray hiss into a foam crackle, 0.6 s
    d = 0.6
    n = int(SR * d)
    hiss_d = 0.32
    hn = int(SR * hiss_d)
    hiss = lp2(noise(hiss_d), sweep(9000, 4000, hiss_d))
    hiss = highpass(hiss, 1800) * env(hn, 0.004, 0.05, 0.85, 0.08) * 0.7
    r = np.random.default_rng(31)
    fn = int(SR * 0.42)
    foam = np.zeros(fn)
    k = 220
    idx = np.sort(r.choice(fn, k, replace=False))
    foam[idx] = r.uniform(-1, 1, k) * np.linspace(1, 0.3, k)
    foam = bandpass(foam, 900, 5000) * env(fn, 0.02, 0.1, 0.7, 0.2) * 2.2
    fizz = bandpass(noise(0.42), 2500, 7000) * env(fn, 0.04, 0.1, 0.3, 0.25) * 0.18
    out = mix(hiss, at(foam, 0.18), at(fizz, 0.18))
    return space(out[:n], P["tail"] * 0.4, 0.6)[:n]


def b_w(P):  # velcro rip, snap-on click, soft shield hum
    rip = _velcro(0.22) * 0.8
    click_d = 0.05
    click = mix(bandpass(noise(click_d), 1500, 5000) * perc(int(SR * click_d), decay=0.004),
                osc(np.full(int(SR * click_d), 900.0), shape="sine") * perc(int(SR * click_d), decay=0.01) * 0.5)
    hd = 0.6
    hn = int(SR * hd)
    hum = (osc(np.full(hn, 196.0), shape="sine") + osc(np.full(hn, 294.0), shape="sine") * 0.5
           + osc(np.full(hn, 197.5), shape="sine") * 0.6)
    hum = hum * (0.85 + 0.15 * np.sin(phase(np.full(hn, 5.0)))) * env(hn, 0.06, 0.15, 0.6, 0.3) * 0.28
    air = _air(hd, 2000, 6000) * env(hn, 0.08, 0.1, 0.3, 0.3) * 0.07
    return space(mix(rip, at(click, 0.23), at(mix(hum, air), 0.25)), P["tail"] * 0.6)


def b_e(P):  # inflate puff, whoosh, heavy padded landing thud
    pd = 0.16
    pn = int(SR * pd)
    puff = lp2(noise(pd), sweep(600, 3500, pd)) * env(pn, 0.01, 0.06, 0.5, 0.06) * 0.6
    puff = mix(puff, osc(sweep(120, 260, pd), shape="sine") * env(pn, 0.01, 0.05, 0.4, 0.06) * 0.3)
    wd = 0.38
    wn = int(SR * wd)
    x = np.linspace(0, 1, wn)
    whoosh = lp2(highpass(noise(wd), 250), 600 + 2600 * np.sin(np.pi * x))
    whoosh = whoosh * np.sin(np.pi * x) ** 1.5 * 0.55
    ld = 0.5
    ln = int(SR * ld)
    thud = _thump(130, 38, ld, 0.12, 3.0) * 1.0
    pad = lp2(noise(ld), 700) * perc(ln, decay=0.05) * 0.6
    squish = _air(0.25, 800, 3000) * env(int(SR * 0.25), 0.005, 0.1, 0.2, 0.12) * 0.2
    return space(mix(puff, at(whoosh, 0.1), at(thud, 0.46), at(pad, 0.46), at(squish, 0.48)), P["tail"] * 0.5)


def b_r(P):  # ripcord zip, rush of air, canvas going taut, 1 s
    d = 1.0
    n = int(SR * d)
    zd = 0.18
    zn = int(SR * zd)
    zip_rate = sweep(80, 260, zd)
    zgate = (0.5 + 0.5 * np.sin(phase(zip_rate))) ** 6
    zipper = bandpass(noise(zd), 1500, 7000) * zgate * env(zn, 0.003, 0.02, 0.9, 0.02) * 1.0
    rd = 0.7
    rn = int(SR * rd)
    rush = lp2(noise(rd), sweep(400, 5000, rd)) * env(rn, 0.04, 0.2, 0.75, 0.25) * 0.75
    rumble = osc(sweep(55, 95, rd), shape="sine") * env(rn, 0.08, 0.2, 0.6, 0.25) * 0.35
    canvas = _canvas(0.45, True) * 0.55
    td = 0.25
    tn = int(SR * td)
    taut = mix(_thump(210, 120, td, 0.05, 2.0) * 0.7,
               bandpass(noise(td), 300, 1800) * perc(tn, decay=0.03) * 0.5)
    out = mix(zipper, at(rush, 0.14), at(rumble, 0.14), at(canvas, 0.4), at(taut, 0.74))
    out = space(out, P["tail"] + 0.05, 1.1)[:n]
    return fade_out(out, 0.06)


def b_r_pop(P):  # balloon pop with tearing canvas and a low whomp
    pd = 0.06
    pop = mix(highpass(noise(pd), 600) * perc(int(SR * pd), decay=0.008) * 1.2,
              drive(osc(sweep(900, 200, pd), shape="sine"), 3) * perc(int(SR * pd), decay=0.01) * 0.6)
    td = 0.45
    tn = int(SR * td)
    r = np.random.default_rng(41)
    tear = np.zeros(tn)
    k = int(tn * 0.06)
    idx = r.choice(tn, k, replace=False)
    tear[idx] = r.uniform(-1, 1, k)
    tear = bandpass(tear + noise(td) * 0.35, 600, 4500) * env(tn, 0.005, 0.1, 0.7, 0.25) * 0.8
    wd = 0.6
    whomp = _thump(90, 32, wd, 0.16, 3.5) * 0.9
    gust = lp2(noise(0.5), sweep(3000, 300, 0.5)) * perc(int(SR * 0.5), decay=0.12) * 0.5
    return space(mix(pop, at(tear, 0.02), whomp, gust), P["tail"] + 0.1, 1.2)


def b_r_deflate(P):  # long soft sigh of air
    d = 1.6
    n = int(SR * d)
    x = np.linspace(0, 1, n)
    sigh = lp2(noise(d), 600 + 2800 * (1 - x) ** 1.5)
    sigh = highpass(sigh, 200) * env(n, 0.15, 0.3, 0.7, 0.8) * 0.7
    flutter = (0.85 + 0.15 * np.sin(phase(sweep(14, 6, d, "lin"))))
    body = osc(sweep(150, 90, d), shape="sine") * env(n, 0.2, 0.4, 0.4, 0.8) * 0.12
    return space(mix(sigh * flutter, body), P["tail"] * 0.6)


def b_passive_off(P):  # short valve hiss
    d = 0.28
    n = int(SR * d)
    tick = bandpass(noise(0.015), 2000, 6000) * perc(int(SR * 0.015), decay=0.003) * 0.6
    hiss = highpass(lp2(noise(d), sweep(7000, 3500, d)), 2200) * env(n, 0.006, 0.05, 0.7, 0.12) * 0.7
    return space(mix(tick, at(hiss, 0.01)), P["tail"] * 0.3)


def b_death(P):  # long deflating hiss, canvas flop, tired exhale
    hd = 1.5
    hn = int(SR * hd)
    x = np.linspace(0, 1, hn)
    hiss = highpass(lp2(noise(hd), 900 + 3600 * (1 - x) ** 2), 300) * env(hn, 0.03, 0.4, 0.6, 0.7) * 0.6
    sag = osc(sweep(220, 70, hd), shape="sine") * env(hn, 0.05, 0.5, 0.4, 0.6) * 0.2
    flop_d = 0.45
    fn = int(SR * flop_d)
    flop = mix(_canvas(flop_d, False) * 0.6, _thump(110, 45, flop_d, 0.1, 2.5) * 0.8,
               lp2(noise(flop_d), 900) * perc(fn, decay=0.06) * 0.4)
    ed = 0.7
    en = int(SR * ed)
    exhale = bandpass(noise(ed), 500, 2400) * env(en, 0.08, 0.2, 0.5, 0.35) * 0.35
    exhale = lp2(exhale, sweep(2400, 700, ed))
    return space(mix(hiss, sag, at(flop, 1.05), at(exhale, 1.45)), P["tail"] + 0.1, 1.2)


# ------------------------------------------------------------------ Zerus
# Zerus, Shroud skimmer (Drifter): violet nebula dust he can spread into a
# cloud (Shroud Form) or pull tight into black glass (Condensed Form). Shroud
# sounds are airy: soft hiss, sand grains, low breathy thumps. Condensed
# sounds are hard: glassy clicks, a high ringing edge, shatters. Every slot is
# bespoke (BESPOKE below): q/w/e are the Shroud kit, cq/cw/ce the Condensed
# kit, r_condense / r_release the two directions of Phase Change, attack /
# attack_condensed the two basic attacks (core/audio.gd picks by zerus_form).

def _z_rng(seed):
    return np.random.default_rng(seed)


def _z_dust(d, lo=900, hi=6000, seed=41):
    """Dust: soft noise with a sparse layer of sand grains in it."""
    n = int(SR * d)
    r = _z_rng(seed)
    grains = np.zeros(n)
    k = max(1, int(n * 0.004))
    idx = r.choice(n, k, replace=False)
    grains[idx] = r.uniform(-1, 1, k)
    return mix(bandpass(r.uniform(-1, 1, n), lo, hi) * 0.6, bandpass(grains, 1500, 8000) * 2.0)


def _z_glass(f, d=0.25, decay=0.06, bright=1.0):
    """A struck shard of black glass: inharmonic FM partials, fast decay."""
    n = int(SR * d)
    body = fm(np.full(n, f), 2.76, 1.6 * bright) * perc(n, decay=decay)
    over = osc(np.full(n, f * 2.41), shape="sine") * perc(n, decay=decay * 0.5) * 0.35
    click = highpass(noise(0.006), 4000) * perc(int(SR * 0.006), decay=0.0015) * 0.6
    return mix(body * 0.55, over, click)


def _z_shatter(d=0.5, seed=7, scale=1.0, low=1.0):
    """Glass breaking into dust: a crack, a spray of shards, then a hiss."""
    r = _z_rng(seed)
    crack = mix(bandpass(r.uniform(-1, 1, int(SR * 0.05)), 1500, 9000) * perc(int(SR * 0.05), decay=0.01),
                drive(osc(sweep(220 * low, 60 * low, 0.18), shape="sine"), 2.5) * perc(int(SR * 0.18), decay=0.05) * 0.7)
    shards = [at(_z_glass(r.uniform(1800, 4200), 0.18, r.uniform(0.02, 0.05)) * r.uniform(0.15, 0.35) * scale,
                 0.01 + r.uniform(0, d * 0.45)) for _ in range(int(9 * scale))]
    hiss = _z_dust(d, 2000, 8000, seed + 1) * env(int(SR * d), 0.03, d * 0.3, 0.4, d * 0.5) * 0.35
    return mix(crack, at(hiss, 0.06), *shards)


def z_q(P):  # Dust Bank: an underhand lob, a soft landing thump and a long settling hiss
    lob_d = 0.45
    lob = _z_dust(lob_d, 400, sweep(1500, 4500, lob_d), 11) * np.sin(np.linspace(0, np.pi, int(SR * lob_d))) ** 2 * 0.6
    thump = drive(osc(sweep(130, 45, 0.35), shape="sine"), 2.2) * perc(int(SR * 0.35), decay=0.1)
    puff = lp2(noise(0.3), sweep(5000, 600, 0.3)) * perc(int(SR * 0.3), decay=0.06) * 0.7
    hd = 1.1
    hiss = _z_dust(hd, 1200, 6000, 12) * env(int(SR * hd), 0.08, 0.2, 0.55, 0.6) * 0.35
    swirl = hiss * (0.75 + 0.25 * np.sin(phase(np.full(len(hiss), 2.2))))
    return space(mix(lob, at(thump, 0.5), at(puff, 0.5), at(swirl, 0.55)), P["tail"], 1.1)


def z_w(P):  # Veil Ring: a wind rising all the way round, with a static crackle in it
    d = 1.0
    n = int(SR * d)
    wind = lp2(_z_dust(d, 300, 5000, 21), sweep(500, 4500, d)) * env(n, 0.5, 0.1, 0.7, 0.35) * 0.8
    pan = 0.6 + 0.4 * np.sin(phase(sweep(1.5, 6.0, d)))
    whistle = osc(sweep(380, 760, d), shape="sine") * env(n, 0.45, 0.1, 0.4, 0.35) * 0.08
    r = _z_rng(22)
    crack = mix(*[at(bandpass(r.uniform(-1, 1, int(SR * 0.02)), 2500, 9000) * perc(int(SR * 0.02), decay=0.003) * r.uniform(0.2, 0.5),
                     r.uniform(0.35, 0.95)) for _ in range(14)])
    return space(mix(wind * pan, whistle, crack), P["tail"], 1.1)


def z_e(P):  # Inversion: dust rushing backwards into a fist, then a heavy thud
    d = 0.55
    n = int(SR * d)
    rush = _z_dust(d, 600, 7000, 31) * np.linspace(0.05, 1.0, n) ** 2.2 * 0.8
    rush = lp2(rush, sweep(1200, 7000, d))
    suck = osc(sweep(90, 420, d), shape="sine") * np.linspace(0, 1, n) ** 2 * 0.25
    thud = drive(osc(sweep(160, 38, 0.4), shape="sine"), 3.0) * perc(int(SR * 0.4), decay=0.11)
    grit = _z_dust(0.25, 1500, 6000, 32) * perc(int(SR * 0.25), decay=0.05) * 0.4
    return space(mix(rush, suck, at(thud, d - 0.02), at(grit, d - 0.02)), P["tail"], 1.0)


def z_cq(P):  # Wick: a taut thread humming, pulsing four times as it draws dust in
    d = 2.05
    n = int(SR * d)
    hum = mix(osc(np.full(n, 196.0), shape="saw"), osc(np.full(n, 197.6), shape="saw")) * 0.5
    hum = bandpass(hum, 300, 2500) * env(n, 0.05, 0.1, 0.8, 0.15) * 0.3
    snap = _z_glass(1500, 0.2, 0.03) * 0.5
    pulses = [at(mix(osc(sweep(900, 600, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.04) * 0.4,
                     _z_dust(0.12, 2500, 8000, 40 + k) * perc(int(SR * 0.12), decay=0.03) * 0.4), 0.45 + 0.5 * k)
              for k in range(4)]
    return space(mix(snap, hum, *pulses), P["tail"] * 0.6)


def z_cw(P):  # Seep: Zerus pours into a streak of sand and reforms with a glass click
    d = 0.5
    n = int(SR * d)
    sand = _z_dust(d, 800, sweep(3000, 9000, d), 51) * np.sin(np.linspace(0, np.pi, n)) ** 1.5
    whoosh = lp2(noise(d), sweep(800, 5000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 3 * 0.5
    reform = mix(_z_glass(1250, 0.2, 0.04) * 0.6, at(_z_glass(1870, 0.15, 0.03) * 0.4, 0.03))
    return space(mix(sand, whoosh, at(reform, d - 0.08)), P["tail"] * 0.7)


def z_ce(P):  # Crystallize: a freezing crackle climbing as the shells form (the shatter is passive_crystallize)
    d = 0.55
    n = int(SR * d)
    r = _z_rng(61)
    ticks = mix(*[at(_z_glass(r.uniform(2000, 5000) * (1 + t), 0.08, 0.01) * (0.15 + 0.3 * t), t * 0.48)
                  for t in np.sort(r.uniform(0, 1, 26))])
    frost = _z_dust(d, 3000, 10000, 62) * np.linspace(0.1, 1, n) * 0.25
    tone = fm(sweep(520, 1040, d), 1.5, 1.2) * np.linspace(0, 1, n) ** 2 * 0.2
    clench = drive(osc(sweep(110, 60, 0.2), shape="sine"), 2.0) * perc(int(SR * 0.2), decay=0.05) * 0.5
    return space(mix(clench, ticks, frost, tone), P["tail"] * 0.8)


def z_r_condense(P):  # Phase Change to Condensed: a sharp inhale and the plates clacking shut
    d = 0.3
    n = int(SR * d)
    inhale = _z_dust(d, 1000, 8000, 71) * np.linspace(0.1, 1, n) ** 2 * 0.8
    inhale = lp2(inhale, sweep(2000, 8000, d))
    clack = mix(_z_glass(780, 0.3, 0.05, 1.3), at(_z_glass(1170, 0.25, 0.04, 1.2) * 0.8, 0.035),
                drive(osc(sweep(200, 70, 0.15), shape="sine"), 2.5) * perc(int(SR * 0.15), decay=0.04) * 0.6)
    ring = fm(np.full(int(SR * 0.6), 1560.0), 2.0, 0.6) * perc(int(SR * 0.6), decay=0.2) * 0.15
    return space(mix(inhale, at(clack, d - 0.02), at(ring, d)), P["tail"] * 0.8)


def z_r_release(P):  # Phase Change to Shroud: plates loosen, then dust bursts outward into a soft rush
    d = 0.8
    n = int(SR * d)
    crack = _z_shatter(0.3, 72, 0.5) * 0.5
    burst = lp2(noise(0.25), sweep(6000, 900, 0.25)) * perc(int(SR * 0.25), decay=0.07) * 0.7
    rush = _z_dust(d, 400, 5000, 73) * env(n, 0.01, 0.2, 0.5, 0.5) * 0.6
    boom = drive(osc(sweep(90, 40, 0.3), shape="sine"), 1.8) * perc(int(SR * 0.3), decay=0.09) * 0.6
    return space(mix(crack, at(burst, 0.04), at(boom, 0.04), at(rush, 0.06)), P["tail"], 1.1)


def z_attack(P):  # Shroud basic attack: a dust bolt flicked off the fingers (puff, then a dry crack)
    d = 0.22
    n = int(SR * d)
    puff = lp2(_z_dust(d, 500, 5000, 81), sweep(5000, 1200, d)) * perc(n, decay=0.05) * 0.8
    tone = osc(sweep(700, 300, d), shape="tri") * perc(n, decay=0.04) * 0.25
    crack = bandpass(noise(0.025), 2000, 9000) * perc(int(SR * 0.025), decay=0.004) * 0.6
    return space(mix(puff, tone, at(crack, 0.03)), P["tail"] * 0.5)


def z_attack_condensed(P):  # Condensed basic attack: a fast, sharp glassy slice off the forearm blade
    d = 0.2
    n = int(SR * d)
    swish = bandpass(noise(d), 1500, sweep(3000, 9000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.7
    edge = fm(sweep(2600, 1900, d), 2.76, 1.0) * perc(n, decay=0.045) * 0.35
    tick = _z_glass(2200, 0.12, 0.02) * 0.5
    return space(mix(swish, at(edge, 0.05), at(tick, 0.06)), P["tail"] * 0.45)


def z_death(P):  # a long dusty exhale, the plates shattering, the dust hissing away
    d = 1.6
    n = int(SR * d)
    ed = 0.9
    exhale = lp2(_z_dust(ed, 300, 4000, 91), sweep(3000, 500, ed)) * env(int(SR * ed), 0.08, 0.3, 0.6, 0.4) * 0.6
    sink = osc(sweep(220, 60, ed), shape="tri") * env(int(SR * ed), 0.05, 0.4, 0.4, 0.4) * 0.2
    shatter = _z_shatter(0.6, 92, 1.0, 0.8)
    hiss = _z_dust(0.9, 1500, 7000, 93) * env(int(SR * 0.9), 0.05, 0.2, 0.4, 0.6) * 0.3
    out = mix(exhale, sink, at(shatter, 0.6), at(hiss, 0.85))
    return space(out[: n + int(SR * 0.3)], P["tail"] + 0.15, 1.2)


def z_residue(P):  # Residue gained: one faint grain tick (fires per stack, so tiny and quiet)
    d = 0.12
    n = int(SR * d)
    tick = _z_glass(3300, d, 0.012, 0.6) * 0.6
    grain = _z_dust(0.05, 3000, 9000, 101) * perc(int(SR * 0.05), decay=0.01) * 0.3
    return mix(tick, grain)


def z_residue_full(P):  # Residue at 6: a two-note violet chime (the target can be executed)
    m = int(SR * 0.5)
    a = fm(np.full(m, 1318.5), 2.0, 0.8) * perc(m, decay=0.14) * 0.4
    b = fm(np.full(m, 1975.5), 2.0, 0.8) * perc(m, decay=0.16) * 0.4
    return space(mix(a, at(b, 0.08)), P["tail"] * 0.8)


def z_crystallize(P):  # a shell on one target shattering into dust (once per target hit)
    return space(_z_shatter(0.5, 111, 1.0), P["tail"] * 0.6)


def z_execute(P):  # the execute: a heavier, lower shatter with a bright violet flash ring
    flash = fm(np.full(int(SR * 0.9), 880.0), 1.5, 1.4) * perc(int(SR * 0.9), decay=0.3) * 0.3
    sub = drive(osc(sweep(120, 32, 0.6), shape="sine"), 3.0) * perc(int(SR * 0.6), decay=0.18) * 0.8
    return space(mix(_z_shatter(0.8, 121, 1.6, 0.6), sub, at(flash, 0.02)), P["tail"] + 0.1, 1.2)


# Champions whose every sound is bespoke: {id: {file suffix: fn}}. Written to
# audio/sfx/champions/<id>_<suffix>.wav without reading data/<id>.tres.
BESPOKE_PROFILES = {
    "bivouac": dict(pitch=1.0, wave="sine", band=(500, 4000), grit=0, tail=0.25),
    "zerus": dict(pitch=1.0, wave="tri", band=(900, 6000), grit=0, tail=0.3),
}
BESPOKE = {
    "bivouac": {"attack": b_attack, "q": b_q, "w": b_w, "e": b_e, "r": b_r,
                "r_pop": b_r_pop, "r_deflate": b_r_deflate,
                "passive_off": b_passive_off, "death": b_death},
    "zerus": {"q": z_q, "w": z_w, "e": z_e, "cq": z_cq, "cw": z_cw, "ce": z_ce,
              "r": z_r_condense, "r_condense": z_r_condense, "r_release": z_r_release,
              "attack": z_attack, "attack_condensed": z_attack_condensed, "death": z_death,
              "passive_residue": z_residue, "passive_residue_full": z_residue_full,
              "passive_crystallize": z_crystallize, "passive_execute": z_execute},
}
# Voyagers whose death has its own recipe instead of the profile's generic fall.
OWN_DEATHS = {"epoch": d_epoch}


# ------------------------------------------------------------------ data


# ---- Roche (Halcyon tidal Enchanter) and Vela (Halcyon sail-rigged Marksman)
# Kept in one block (PROFILES/PASSIVES updated here) so it merges cleanly next to other kits.

def m_tide(P, s):  # Roche: a glassy moon shimmer over a soft wave swell
    d = 0.32
    swell = lp2(noise(d), sweep(300, 1400, d)) * np.sin(np.linspace(0, np.pi, int(SR * d))) ** 2 * 0.35
    glint = osc(np.full(int(SR * 0.14), 2637.0), shape="sine") * perc(int(SR * 0.14), decay=0.05) * 0.25
    return mix(swell, at(glint, 0.12), at(glint * 0.6, 0.2))


def m_canvas(P, s):  # Vela: a taut canvas snap and a short wind gust
    snap = mix(bandpass(noise(0.03), 600, 3000) * perc(int(SR * 0.03), decay=0.006) * 0.7,
               osc(sweep(260, 120, 0.05), shape="sine") * perc(int(SR * 0.05), decay=0.015) * 0.5)
    gust = bandpass(noise(0.25), sweep(800, 2400, 0.25), sweep(2000, 5000, 0.25)) * env(int(SR * 0.25), 0.05, 0.1, 0.3, 0.08) * 0.3
    return mix(snap, at(gust, 0.03))


PROFILES.update({
    "roche": dict(pitch=0.85, wave="fm", fmr=1.5, band=(800, 6000), grit=0, tail=0.35, motif=m_tide, mg=0.85),
    "vela":  dict(pitch=1.15, wave="sine", band=(1500, 8000), grit=0, tail=0.2, motif=m_canvas, mg=0.8),
})


def _glass_crack(amt=1.0):
    cr = mix(*[at(bandpass(noise(0.02), 2500, 10000) * perc(int(SR * 0.02), decay=0.004) * 0.5 * amt, 0.011 * k + 0.004 * (k % 2)) for k in range(6)])
    ring = osc(np.full(int(SR * 0.3), 3520.0), shape="sine") * perc(int(SR * 0.3), decay=0.08) * 0.15 * amt
    return mix(cr, ring)


def _wave(d=0.6, lo=200, hi=1600, g=0.5):
    n = int(SR * d)
    return lp2(noise(d), sweep(lo, hi, d) * np.sin(np.linspace(0, np.pi, n)) + lo) * np.sin(np.linspace(0, np.pi, n)) ** 1.6 * g


def k_roche_fracture(P, d):  # Fracture Line: a shard flicked forward with a whoosh, glass crack on impact
    flick = k_skillshot(P, 0.25) * 0.6
    whoosh = bandpass(noise(0.2), sweep(1200, 5000, 0.2), 9000) * perc(int(SR * 0.2), decay=0.06) * 0.4
    return mix(flick, whoosh, at(_glass_crack(1.0), 0.2))


def k_roche_turn(P, d):  # Turn the Tide: a wave swell rising, then a bright shield chime
    chime = mix(V(P, 1318.0, 0.5) * perc(int(SR * 0.5), decay=0.18) * 0.35, V(P, 1976.0, 0.5) * perc(int(SR * 0.5), decay=0.14) * 0.22)
    return mix(_wave(0.55, 180, 1800, 0.55), at(chime, 0.4))


def k_roche_tidebind(P, d):  # Tidebind: a chain of small rock clinks, then a low tether hum
    clinks = mix(*[at(bandpass(noise(0.025), 1800, 6000) * perc(int(SR * 0.025), decay=0.006) * 0.5, 0.05 * k) for k in range(5)])
    hum = V(P, 110.0, 0.6) * env(int(SR * 0.6), 0.08, 0.2, 0.5, 0.2) * 0.3
    return mix(clinks, at(hum, 0.2))


def k_roche_limit(P, d):  # Roche Limit: a deep tidal roar, shield-shatter cracks, a sustained ring hum
    roar = _wave(1.6, 60, 900, 0.7)
    sub = osc(sweep(70, 38, 1.4), shape="sine") * env(int(SR * 1.4), 0.1, 0.5, 0.4, 0.5) * 0.6
    hum = V(P, 165.0, 1.6) * env(int(SR * 1.6), 0.3, 0.4, 0.5, 0.6) * 0.22
    cracks = mix(at(_glass_crack(0.9), 0.35), at(_glass_crack(0.7), 0.55), at(_glass_crack(0.6), 0.8))
    return space(mix(roar, sub, at(hum, 0.4), cracks), 0.35, 1.3)


def a_roche(P):  # Roche's attack: a small debris shard bolt with a stony tick
    zap = V(P, sweep(1400, 500, 0.16)) * perc(int(SR * 0.16), decay=0.05) * 0.45
    tick = bandpass(noise(0.02), 1500, 5000) * perc(int(SR * 0.02), decay=0.005) * 0.5
    return space(mix(zap, tick), 0.15)


def d_roche(P):  # Roche's death: the ring collapses into falling rubble
    fall = V(P, sweep(400, 60, 0.9)) * env(int(SR * 0.9), 0.01, 0.4, 0.3, 0.3) * 0.3
    rubble = mix(*[at(bandpass(noise(0.05), 300, 3000) * perc(int(SR * 0.05), decay=0.015) * (0.6 - 0.06 * k), 0.25 + 0.09 * k + 0.02 * (k % 3)) for k in range(8)])
    return space(mix(fall, _glass_crack(0.8), rubble, at(_wave(0.8, 80, 600, 0.3), 0.3)), P["tail"] + 0.15, 1.2)


def p_roche_passive(P):  # Tidal Tithe payout: a soft tidal shimmer
    return space(m_tide(P, 0) * 0.7, 0.2)


def k_vela_sail_shot(P, d):  # Sail Shot: a whip-crack rifle report with a rising whistle
    crack = mix(bandpass(noise(0.04), 1500, 9000) * perc(int(SR * 0.04), decay=0.008) * 0.9,
                osc(sweep(400, 90, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.04) * 0.7)
    whistle = osc(sweep(1800, 4200, 0.35), shape="sine") * env(int(SR * 0.35), 0.02, 0.1, 0.5, 0.15) * 0.2
    return space(mix(crack, at(whistle, 0.03)), 0.2)


def k_vela_unfurl(P, d):  # Unfurl: a big canvas boom, then a wind rush that fades out
    boom = mix(lp2(noise(0.12), 700) * perc(int(SR * 0.12), decay=0.04) * 0.9, osc(sweep(140, 60, 0.2), shape="sine") * perc(int(SR * 0.2), decay=0.07) * 0.6)
    rush = bandpass(noise(1.1), sweep(2000, 600, 1.1), sweep(6000, 2000, 1.1)) * env(int(SR * 1.1), 0.04, 0.3, 0.4, 0.6) * 0.4
    return mix(boom, at(rush, 0.05))


def k_vela_tack(P, d):  # Tack: a rope zip and a boot skid
    zipr = bandpass(noise(0.18), sweep(1500, 6000, 0.18), 9000) * env(int(SR * 0.18), 0.005, 0.1, 0.3, 0.05) * 0.5
    skid = bandpass(noise(0.2), 500, sweep(3500, 1000, 0.2)) * env(int(SR * 0.2), 0.005, 0.1, 0.3, 0.08) * 0.45
    return mix(zipr, at(k_dash(P, 0.3) * 0.5, 0.05), at(skid, 0.15))


def k_vela_solar(P, d):  # Solar Sail: a swelling solar hum with a bright chime as the sail lights
    n = int(SR * 1.6)
    hum = mix(V(P, 220.0, 1.6), V(P, 330.0, 1.6) * 0.6, V(P, 440.0, 1.6) * 0.3) * env(n, 0.6, 0.4, 0.5, 0.5) * 0.28
    shimmer = bandpass(noise(1.6), 5000, 11000) * env(n, 0.8, 0.3, 0.3, 0.4) * 0.12
    chime = mix(V(P, 1760.0, 0.6) * perc(int(SR * 0.6), decay=0.2) * 0.3, V(P, 2637.0, 0.6) * perc(int(SR * 0.6), decay=0.15) * 0.2)
    return space(mix(hum, shimmer, at(chime, 0.55), at(m_canvas(P, 0) * 0.6, 0.0)), 0.3, 1.2)


def a_vela(P):  # Vela's attack: a crisp rifle shot with a short tracer zip
    shot = mix(bandpass(noise(0.03), 1200, 8000) * perc(int(SR * 0.03), decay=0.007) * 0.8,
               osc(sweep(320, 100, 0.08), shape="sine") * perc(int(SR * 0.08), decay=0.03) * 0.5)
    zipr = osc(sweep(3000, 1500, 0.1), shape="sine") * perc(int(SR * 0.1), decay=0.04) * 0.12
    return space(mix(shot, at(zipr, 0.01)), 0.12)


def d_vela(P):  # Vela's death: the sails fold and drift down, a last fading gust
    folds = mix(*[at(lp2(noise(0.1), 1100) * perc(int(SR * 0.1), decay=0.03) * 0.5, 0.06 + 0.14 * k) for k in range(4)])
    fall = V(P, sweep(600, 120, 0.9)) * env(int(SR * 0.9), 0.01, 0.4, 0.3, 0.3) * 0.25
    gust = bandpass(noise(1.0), 400, 2500) * env(int(SR * 1.0), 0.1, 0.3, 0.3, 0.5) * 0.3
    return space(mix(folds, fall, at(gust, 0.3)), P["tail"] + 0.15, 1.2)


def p_vela_passive(P):  # Trade Wind step / Full Sail ready: a soft canvas snap
    return space(m_canvas(P, 0) * 0.6, 0.15)


OWN_ABILITIES["roche"] = {"Q": (k_roche_fracture, 0.5), "W": (k_roche_turn, 0.9), "E": (k_roche_tidebind, 0.8), "R": (k_roche_limit, 1.8)}
OWN_ABILITIES["vela"] = {"Q": (k_vela_sail_shot, 0.4), "W": (k_vela_unfurl, 1.2), "E": (k_vela_tack, 0.45), "R": (k_vela_solar, 1.8)}
OWN_ATTACK["roche"] = a_roche
OWN_ATTACK["vela"] = a_vela
OWN_DEATH["roche"] = d_roche
OWN_DEATH["vela"] = d_vela
PASSIVES.update({"roche": {"passive": p_roche_passive}, "vela": {"passive": p_vela_passive}})


# ------------------------------------------------------------------ Torque and Klaxon
# Torque (Kestrel juggernaut): heavy steel, a flywheel whir that rises with
# stored spin, ratchets and a giant spanner. Klaxon (Kestrel alarm robot):
# sirens, horn blasts, relay clicks and heavy metal footfalls. Kept in one
# block (PROFILES/PASSIVES updated here) so it merges cleanly next to other kits.

def m_flywheel(P, s):  # Torque: a short rising flywheel whir and a ratchet click
    whir = osc(sweep(90, 160, 0.16), shape="saw") * env(int(SR * 0.16), 0.02, 0.06, 0.5, 0.06) * 0.18
    click = bandpass(noise(0.02), 1500, 6000) * perc(int(SR * 0.02), decay=0.005) * 0.4
    return mix(lp2(whir, 1200), at(click, 0.1))


def m_siren(P, s):  # Klaxon: a short two-tone siren whoop
    whoop = osc(sweep(600, 950, 0.14), shape="square") * env(int(SR * 0.14), 0.01, 0.05, 0.6, 0.05) * 0.12
    return lp2(whoop, 2600)


def _clang(g=1.0, f=1.0, d=0.35):
    """A heavy steel clang: low thud plus inharmonic ring."""
    n = int(SR * d)
    body = osc(sweep(150 * f, 60 * f, d), shape="sine") * perc(n, decay=0.1) * 0.9
    ring = mix(*[osc(np.full(n, 420.0 * f * r), shape="sine") * perc(n, decay=0.18 / r) * (0.22 / r) for r in (1.0, 1.47, 2.09)])
    hit = bandpass(noise(0.05), 600, 5000) * perc(int(SR * 0.05), decay=0.012) * 0.6
    return mix(body, ring, hit) * g


def _ratchet(g=1.0, clicks=6, rate=0.035, f0=2500.0):
    return mix(*[at(bandpass(noise(0.015), f0 * 0.6, f0 * 2.0) * perc(int(SR * 0.015), decay=0.004) * 0.45, rate * k) for k in range(clicks)]) * g


def _whir(d, f0, f1, g=1.0):
    n = int(SR * d)
    return lp2(osc(sweep(f0, f1, d), shape="saw") * env(n, 0.03, d * 0.3, 0.7, d * 0.35), 1500) * 0.25 * g


def _horn(d=0.5, f=330.0, g=1.0):
    """An alarm horn blast: a buzzy chord of square tones."""
    n = int(SR * d)
    tone = mix(*[osc(np.full(n, f * r), shape="square") * 0.12 for r in (1.0, 1.26, 1.5)])
    return lp2(tone * env(n, 0.01, 0.05, 0.85, 0.08), 3200) * g


def _siren(d=0.8, lo=520.0, hi=880.0, cycles=2, g=1.0):
    n = int(SR * d)
    t = np.arange(n) / SR
    f = lo + (hi - lo) * (0.5 - 0.5 * np.cos(2 * np.pi * cycles * t / d))
    return lp2(osc(f, shape="square") * env(n, 0.02, 0.1, 0.8, 0.1) * 0.16, 2800) * g


def k_torque_spanner_swing(P, d):  # Spanner Swing: a heavy whoosh, then a clang
    swoosh = bandpass(noise(0.25), sweep(300, 900, 0.25), sweep(1500, 3500, 0.25)) * env(int(SR * 0.25), 0.05, 0.1, 0.5, 0.08) * 0.45
    return space(mix(swoosh, at(_clang(1.0, 0.9), 0.2), at(_whir(0.3, 160, 70, 0.6), 0.2)), P["tail"] + 0.1, 1.0)


def k_torque_clutch(P, d):  # Clutch: a lever slams and the gears lock with a ratchet
    lever = _clang(0.7, 1.4, 0.25)
    lock = mix(_ratchet(0.8, 5, 0.03), at(osc(sweep(90, 60, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.1) * 0.6, 0.15))
    return space(mix(lever, at(lock, 0.06)), P["tail"] + 0.1, 0.9)


def k_torque_lug_wrench(P, d):  # Lug Wrench: the jaw bites with a clank, then a winch hauls back
    bite = _clang(0.8, 1.2, 0.2)
    haul = mix(_ratchet(0.7, 8, 0.04, 1800.0), _whir(0.4, 120, 220, 0.6))
    return space(mix(bite, at(haul, 0.1)), P["tail"] + 0.1, 0.9)


def k_torque_redline(P, d):  # Redline: the flywheel screams up to overdrive with a grinding roar
    spool = _whir(1.0, 80, 520, 1.2)
    grind = bandpass(noise(1.0), 300, 2400) * env(int(SR * 1.0), 0.2, 0.3, 0.6, 0.3) * 0.25
    stamp = osc(sweep(110, 40, 0.35), shape="sine") * perc(int(SR * 0.35), decay=0.12) * 0.9
    return space(mix(spool, grind, at(stamp, 0.35), at(_clang(0.5, 0.7), 0.35)), P["tail"] + 0.2, 1.2)


def a_torque(P):  # Torque's spanner blow: a short swish and a thick clang
    return space(mix(bandpass(noise(0.08), 400, 2500) * env(int(SR * 0.08), 0.01, 0.03, 0.4, 0.03) * 0.3, at(_clang(0.65, 1.0, 0.25), 0.05)), P["tail"], 0.8)


def d_torque(P):  # Torque's death: the flywheel winds down and he crashes forward
    wind = _whir(1.0, 200, 30, 1.0)
    crash = mix(_clang(0.9, 0.6, 0.45), bandpass(noise(0.2), 200, 1800) * perc(int(SR * 0.2), decay=0.06) * 0.6)
    return space(mix(wind, at(crash, 0.7)), P["tail"] + 0.25, 1.3)


def p_torque_passive(P):  # Flywheel: a ratcheting wind-up as spin is stored
    return space(mix(_ratchet(0.6, 4, 0.05, 2000.0), _whir(0.25, 100, 180, 0.5)), 0.15, 0.6)


def k_klaxon_siren_pulse(P, d):  # Siren Pulse: a hard horn blast down the line
    return space(mix(_horn(0.45, 300.0, 1.0), at(_horn(0.2, 360.0, 0.5), 0.3)), P["tail"] + 0.15, 1.1)


def k_klaxon_red_light(P, d):  # Red Light: relays click and a low steady warning tone braces
    clicks = mix(*[at(bandpass(noise(0.012), 2000, 7000) * perc(int(SR * 0.012), decay=0.003) * 0.5, 0.05 * k) for k in range(3)])
    tone = lp2(osc(np.full(int(SR * 0.6), 220.0), shape="square") * env(int(SR * 0.6), 0.03, 0.1, 0.7, 0.2) * 0.14, 1400)
    return space(mix(clicks, at(tone, 0.12), at(_clang(0.4, 1.3, 0.2), 0.12)), P["tail"] + 0.1, 0.9)


def k_klaxon_all_hands(P, d):  # All Hands: heavy charging footfalls under a rising whoop
    steps = mix(*[at(osc(sweep(120, 50, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.04) * 0.6, 0.12 * k) for k in range(4)])
    return space(mix(steps, _siren(0.5, 500.0, 900.0, 1, 0.8), at(k_dash(P, 0.3) * 0.6, 0.05)), P["tail"] + 0.1, 1.0)


def k_klaxon_red_alert(P, d):  # Red Alert: a full wailing siren that ends in a horn blast
    return space(mix(_siren(1.2, 480.0, 960.0, 3, 1.0), at(_horn(0.5, 260.0, 1.0), 1.15), at(_clang(0.6, 0.7), 1.15)), P["tail"] + 0.25, 1.3)


def a_klaxon(P):  # Klaxon's hammer-fist punch: a metal thump and a relay click
    thump = osc(sweep(140, 60, 0.18), shape="sine") * perc(int(SR * 0.18), decay=0.06) * 0.8
    return space(mix(thump, bandpass(noise(0.04), 500, 3500) * perc(int(SR * 0.04), decay=0.01) * 0.5, at(_ratchet(0.3, 1), 0.08)), P["tail"], 0.8)


def d_klaxon(P):  # Klaxon's death: the siren slurs down and cuts out, then a heavy crash
    n = int(SR * 0.9)
    t = np.arange(n) / SR
    slur = lp2(osc(700.0 * np.exp(-t * 2.2), shape="square") * env(n, 0.01, 0.2, 0.7, 0.2) * 0.14, 2200)
    crash = mix(_clang(0.9, 0.6, 0.45), bandpass(noise(0.2), 200, 1800) * perc(int(SR * 0.2), decay=0.06) * 0.6)
    return space(mix(slur, at(crash, 0.8)), P["tail"] + 0.25, 1.3)


def p_klaxon_passive(P):  # Drawn Fire: a short alarm chirp on a taunted target
    chirp = lambda f: lp2(osc(sweep(f, f * 1.4, 0.07), shape="square") * perc(int(SR * 0.07), decay=0.025) * 0.15, 2600)
    return space(mix(chirp(700.0), at(chirp(900.0), 0.1)), 0.2, 0.6)


PROFILES.update({
    "torque": dict(pitch=0.65, wave="saw", band=(300, 4000), grit=3, tail=0.22, motif=m_flywheel, mg=0.8),
    "klaxon": dict(pitch=0.75, wave="square", band=(400, 5000), grit=2, tail=0.25, motif=m_siren, mg=0.8),
})
OWN_ABILITIES["torque"] = {"Q": (k_torque_spanner_swing, 0.7), "W": (k_torque_clutch, 0.6), "E": (k_torque_lug_wrench, 0.7), "R": (k_torque_redline, 1.5)}
OWN_ABILITIES["klaxon"] = {"Q": (k_klaxon_siren_pulse, 0.8), "W": (k_klaxon_red_light, 0.8), "E": (k_klaxon_all_hands, 0.8), "R": (k_klaxon_red_alert, 1.9)}
OWN_ATTACK["torque"] = a_torque
OWN_ATTACK["klaxon"] = a_klaxon
OWN_DEATH["torque"] = d_torque
OWN_DEATH["klaxon"] = d_klaxon
PASSIVES.update({"torque": {"passive": p_torque_passive}, "klaxon": {"passive": p_klaxon_passive}})
# ---- The Drone Druid (Drifter minion-wave Enchanter): every sound bespoke.
# Insect drones (thorny bees, wasps, beetles), a wooden trellis staff, root
# cracks and pod hatches, a honey-lantern chime. Kept in one block.

def dd_buzz(f, d, pw=0.25, wob=38.0, cut=2400.0, amp=0.35):
    n = int(SR * d)
    tone = osc(f if not np.isscalar(f) else np.full(n, float(f)), shape="square", pw=pw)[:n]
    am = 0.65 + 0.35 * np.sin(phase(np.full(n, wob)))
    return lp2(tone * am, cut) * amp


def dd_swarm(f0, f1, d, count=5, cut=2600.0, amp=0.3):
    parts = []
    for k in range(count):
        det = 1.0 + 0.045 * (k - count / 2)
        parts.append(at(dd_buzz(sweep(f0 * det, f1 * det, d), d, 0.2 + 0.03 * k, 30 + 7 * k, cut, 1.0) * env(int(SR * d), 0.04, 0.2, 0.6, 0.2), 0.012 * k))
    return mix(*parts) * amp


def dd_crack(f=110.0, amp=0.6):
    snap = bandpass(noise(0.05), 900, 5000) * perc(int(SR * 0.05), decay=0.01) * 0.7
    thump = osc(sweep(f * 1.8, f * 0.6, 0.18), shape="sine") * perc(int(SR * 0.18), decay=0.06) * 0.8
    splint = mix(*[at(bandpass(noise(0.02), 1500, 6000) * perc(int(SR * 0.02), decay=0.005) * 0.4, 0.03 + 0.025 * k) for k in range(4)])
    return mix(snap, thump, splint) * amp


def dd_hatch(f=380.0, amp=0.5):
    d = 0.22
    bloop = osc(sweep(f, f * 2.1, d), shape="sine") * env(int(SR * d), 0.01, 0.08, 0.3, 0.1)
    pop = lp2(noise(0.03), 3000) * perc(int(SR * 0.03), decay=0.008) * 0.6
    return mix(bloop, at(pop, 0.16)) * amp


def dd_rustle(d=0.35, lo=1500, hi=7000, amp=0.25):
    n = int(SR * d)
    grain = bandpass(noise(d), lo, hi) * (0.4 + 0.6 * np.abs(np.sin(np.linspace(0, 9 * np.pi, n))))
    return grain * env(n, 0.03, 0.1, 0.5, 0.15) * amp


def dd_chime(freqs, d=0.6, amp=0.22):
    return mix(*[at(osc(np.full(int(SR * d), float(f)), shape="sine") * perc(int(SR * d), decay=0.22), 0.05 * i) for i, f in enumerate(freqs)]) * amp


def dd_q1(P):  # Sprout: staff planted, roots crack, a leafy pod opens and a small drone buzzes off
    return space(mix(dd_crack(120), at(dd_rustle(0.35), 0.06), at(dd_hatch(420), 0.22), at(dd_buzz(sweep(260, 320, 0.4), 0.4, amp=0.2) * env(int(SR * 0.4), 0.05, 0.1, 0.5, 0.2), 0.38)), 0.25)


def dd_q2(P):  # Hornet Nest: papery nest tear, then a sharp wasp whine
    tear = dd_rustle(0.3, 2500, 9000, 0.35)
    wasp = dd_buzz(sweep(520, 760, 0.5), 0.5, pw=0.15, wob=60, cut=4200, amp=0.22) * env(int(SR * 0.5), 0.02, 0.1, 0.6, 0.2)
    return space(mix(dd_crack(150, 0.45), at(tear, 0.04), at(dd_hatch(560, 0.4), 0.2), at(wasp, 0.32)), 0.22)


def dd_q3(P):  # Carapace Hatch: a heavy egg-shell crack and a deep beetle drone
    shell = mix(*[at(dd_crack(70 + 10 * k, 0.5), 0.09 * k) for k in range(3)])
    beetle = dd_buzz(sweep(90, 120, 0.7), 0.7, pw=0.35, wob=18, cut=900, amp=0.4) * env(int(SR * 0.7), 0.08, 0.2, 0.6, 0.3)
    return space(mix(shell, at(dd_hatch(200, 0.45), 0.3), at(beetle, 0.42)), 0.3, 1.2)


def dd_w1(P):  # Thornhide: a rising buzz with a bark creak, thorns bristle
    creak = lp2(osc(sweep(140, 90, 0.4), shape="saw"), 900) * env(int(SR * 0.4), 0.05, 0.1, 0.5, 0.2) * 0.25
    bristle = mix(*[at(bandpass(noise(0.02), 3000, 8000) * perc(int(SR * 0.02), decay=0.004) * 0.35, 0.3 + 0.03 * k) for k in range(6)])
    return space(mix(dd_swarm(240, 380, 0.6, 4, 2000, 0.3), creak, bristle, at(dd_chime([523, 784], 0.4, 0.12), 0.05)), 0.25)


def dd_w2(P):  # Stinger Frenzy: a fast, climbing wasp frenzy
    frenzy = dd_swarm(480, 900, 0.65, 6, 5000, 0.28)
    ticks = mix(*[at(osc(np.full(int(SR * 0.015), 3200.0), shape="square") * perc(int(SR * 0.015), decay=0.004) * 0.12, 0.05 * k) for k in range(10)])
    return space(mix(frenzy, ticks, dd_chime([659, 988], 0.4, 0.12)), 0.22)


def dd_w3(P):  # Commandeer: a low herding horn and a brass yoke clank
    horn = lp2(osc(np.full(int(SR * 0.8), 98.0), shape="saw") + 0.5 * osc(np.full(int(SR * 0.8), 147.0), shape="saw"), 1200) * env(int(SR * 0.8), 0.12, 0.2, 0.7, 0.3) * 0.3
    clank = fm(np.full(int(SR * 0.35), 420.0), 2.76, 4.0) * perc(int(SR * 0.35), decay=0.08) * 0.35
    return space(mix(horn, at(clank, 0.12), at(dd_buzz(sweep(100, 130, 0.6), 0.6, 0.35, 18, 900, 0.25), 0.25)), 0.3, 1.2)


def dd_e1(P):  # Overrun: the staff points, a low swarm roar charges forward
    roar = dd_swarm(170, 260, 0.8, 6, 1800, 0.4)
    stomp = mix(*[at(osc(sweep(90, 50, 0.1), shape="sine") * perc(int(SR * 0.1), decay=0.04) * 0.4, 0.15 + 0.12 * k) for k in range(4)])
    return space(mix(at(roar, 0.03), stomp, dd_chime([392], 0.3, 0.12)), 0.25)


def dd_e2(P):  # Crossfire: a horn call, then a volley of stinger zips
    call = lp2(osc(sweep(330, 440, 0.25), shape="saw"), 2400) * env(int(SR * 0.25), 0.02, 0.1, 0.6, 0.1) * 0.22
    zips = mix(*[at(osc(sweep(2800 - 150 * k, 900, 0.09), shape="sine") * perc(int(SR * 0.09), decay=0.03) * 0.2, 0.2 + 0.045 * k) for k in range(8)])
    return space(mix(call, zips, at(dd_swarm(520, 700, 0.4, 3, 4500, 0.15), 0.18)), 0.2)


def dd_e3(P):  # Bombard: a deep war-horn and a shield thrum, then a cannon thud
    horn = lp2(osc(np.full(int(SR * 0.6), 73.0), shape="saw"), 900) * env(int(SR * 0.6), 0.1, 0.2, 0.6, 0.2) * 0.3
    shield = osc(sweep(300, 600, 0.4), shape="sine") * env(int(SR * 0.4), 0.05, 0.1, 0.5, 0.2) * 0.18
    boom = lp2(noise(0.4), 300) * perc(int(SR * 0.4), decay=0.12) * 0.7
    return space(mix(horn, at(shield, 0.1), at(boom, 0.45)), 0.3, 1.3)


def dd_r(P):  # Brood Shift: a staff tap, the lantern chime and the drones changing pitch
    tap = lp2(noise(0.03), 2500) * perc(int(SR * 0.03), decay=0.006) * 0.6
    morph = dd_buzz(sweep(200, 520, 0.45), 0.45, 0.25, 40, 3000, 0.25) * env(int(SR * 0.45), 0.02, 0.1, 0.5, 0.2)
    return space(mix(tap, at(dd_chime([587, 880, 1175], 0.6, 0.2), 0.02), at(morph, 0.08)), 0.3)


def dd_attack(P):  # attack: a staff flick launches a small drone with a zip
    flick = bandpass(noise(0.04), 600, 3000) * perc(int(SR * 0.04), decay=0.01) * 0.4
    drone = dd_buzz(sweep(420, 900, 0.18), 0.18, 0.2, 55, 3500, 0.3) * perc(int(SR * 0.18), decay=0.08)
    return space(mix(flick, at(drone, 0.01)), 0.12)


def dd_death(P):  # death: the drones scatter in all directions, the staff falls, the lantern goes dark
    scatter = mix(*[at(dd_buzz(sweep(300 + 60 * k, 120 + 40 * k, 0.6), 0.6, 0.2, 30 + 9 * k, 2500, 0.15) * env(int(SR * 0.6), 0.01, 0.2, 0.3, 0.3), 0.04 * k) for k in range(6)])
    staff = mix(lp2(noise(0.06), 1800) * perc(int(SR * 0.06), decay=0.02) * 0.5, at(lp2(noise(0.05), 1400) * perc(int(SR * 0.05), decay=0.02) * 0.3, 0.12))
    dim = osc(sweep(880, 220, 0.9), shape="sine") * env(int(SR * 0.9), 0.01, 0.3, 0.3, 0.4) * 0.15
    return space(mix(scatter, at(staff, 0.5), at(dim, 0.3)), 0.35, 1.2)


def dd_passive(P):  # Hive Tending: a soft warm hive hum with pollen sparkle
    hum = dd_swarm(180, 190, 0.8, 3, 1200, 0.2)
    sparkle = mix(*[at(osc(np.full(int(SR * 0.08), f), shape="sine") * perc(int(SR * 0.08), decay=0.03) * 0.08, 0.1 + 0.15 * i) for i, f in enumerate([2093.0, 2637.0, 3136.0])])
    return space(mix(hum, sparkle), 0.25)


BESPOKE_PROFILES["drone_druid"] = dict(pitch=1.0, wave="sine", band=(300, 5000), grit=0, tail=0.3)
# r/w/e are the Bramble brood's sounds (the plain slots every Voyager has); q is Brood Shift.
BESPOKE["drone_druid"] = {"r": dd_q1, "w": dd_w1, "e": dd_e1, "r1": dd_q1, "r2": dd_q2, "r3": dd_q3, "w1": dd_w1, "w2": dd_w2, "w3": dd_w3,
                          "e1": dd_e1, "e2": dd_e2, "e3": dd_e3, "q": dd_r, "attack": dd_attack,
                          "death": dd_death, "passive": dd_passive}


def read_kit(root, cid):
    """{Q: kind, W: kind, ...} and whether the attack is ranged, from data/<id>.tres."""
    path = os.path.join(root, "data", cid + ".tres")
    if not os.path.exists(path):
        return {}, True  # not on this branch yet: own abilities, ranged attack
    s = open(path).read()
    kit = {}
    for block in re.split(r"\n\[", s):
        k = re.search(r'^key = "(\w)"', block, re.M)
        if k and block.startswith("sub_resource"):
            kd = re.search(r'^kind = "(\w+)"', block, re.M)
            kit[k.group(1)] = (kd.group(1) if kd else "skillshot") + ("+dash" if re.search(r"^dash_to_ally = true", block, re.M) else "")
    ps = re.search(r"^projectile_speed = ([\d.]+)", s, re.M)
    ranged = ps is None or float(ps.group(1)) > 0.0
    return kit, ranged


# ---- Hawser (Halcyon mooring rigger, cable Fighter): braided steel cable
# twangs and whip cracks, a weighted grapnel head that rings bright on a tip
# hit, a dock winch and a heavy anchor. Kept in one block.

def _twang(f=180.0, d=0.5, g=1.0, bend=0.97):
    """A taut steel cable plucked: decaying harmonics with a small pitch sag."""
    n = int(SR * d)
    base = sweep(f, f * bend, d)
    out = mix(*[osc(base * h, shape="sine") * perc(n, decay=d * 0.5 / h) * (0.35 / h) for h in (1, 2, 3, 4.1, 5.3)])
    return lp2(out, 5000) * g


def _crack(g=1.0):
    """A whip crack: a very short, very bright noise snap."""
    snap = bandpass(noise(0.03), 2500, 11000) * perc(int(SR * 0.03), decay=0.004) * 0.9
    body = bandpass(noise(0.06), 800, 3000) * perc(int(SR * 0.06), decay=0.012) * 0.35
    return mix(snap, body) * g


def _tink(f=2600.0, g=1.0, d=0.35):
    """The weighted head's bright ring on a tip hit."""
    n = int(SR * d)
    return mix(*[osc(np.full(n, f * r), shape="sine") * perc(n, decay=0.09 / r) * (0.3 / r) for r in (1.0, 1.51, 2.32)]) * g


def _swish(d=0.22, lo=500.0, hi=3000.0, g=1.0):
    n = int(SR * d)
    return bandpass(noise(d), sweep(lo, hi, d), sweep(lo * 2.5, hi * 2.0, d)) * env(n, d * 0.5, d * 0.2, 0.4, d * 0.25) * 0.4 * g


def m_cable(P, s):  # Hawser: a short taut-cable twang
    return _twang(150.0, 0.18, 0.45)


def k_hawser_whipcrack(P, d):  # Whipcrack: the cable lashes out and cracks at full length with a metallic ring
    return space(mix(_swish(0.2, 400, 2600), at(_crack(1.0), 0.18), at(_tink(1900.0, 0.55, 0.4), 0.19), at(_twang(140.0, 0.4, 0.5), 0.18)), P["tail"] + 0.1, 0.9)


def k_hawser_snag(P, d):  # Snag: the grapnel whirrs out on its line and clamps shut with a clack
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    whirr = bandpass(noise(0.4), 600, 2200) * (0.55 + 0.45 * np.sin(2 * np.pi * (18 + 30 * t) * t)) * env(n, 0.03, 0.1, 0.7, 0.08) * 0.32
    clamp = mix(_clang(0.45, 2.1, 0.18), bandpass(noise(0.02), 2000, 8000) * perc(int(SR * 0.02), decay=0.004) * 0.6)
    return space(mix(whirr, at(clamp, 0.36), at(_twang(220.0, 0.3, 0.4), 0.37)), P["tail"] + 0.1, 0.9)


def k_hawser_belay(P, d):  # Belay: a heavy anchor thunk into the deck, then the rope creaks taut
    thunk = mix(osc(sweep(110, 40, 0.4), shape="sine") * perc(int(SR * 0.4), decay=0.13), _clang(0.6, 0.6, 0.4))
    n = int(SR * 0.6)
    t = np.arange(n) / SR
    creak = bandpass(noise(0.6), 250, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * t)) ** 3 * env(n, 0.08, 0.2, 0.6, 0.2) * 0.4
    return space(mix(thunk, at(creak, 0.15), at(_twang(95.0, 0.6, 0.5, 1.02), 0.12)), P["tail"] + 0.15, 1.0)


def k_hawser_hard_over(P, d):  # Hard Over: the dock winch screams, then a heavy whoosh as two bodies swing round
    winch = lp2(osc(sweep(180, 900, 0.55), shape="saw") * env(int(SR * 0.55), 0.05, 0.2, 0.8, 0.1) * 0.2, 3000)
    clicks = _ratchet(0.6, 8, 0.06, 2200.0)
    whoosh = _swish(0.6, 200, 1400, 1.6)
    land = mix(osc(sweep(120, 45, 0.35), shape="sine") * perc(int(SR * 0.35), decay=0.12) * 0.9, bandpass(noise(0.15), 200, 1500) * perc(int(SR * 0.15), decay=0.05) * 0.5)
    return space(mix(winch, clicks, at(whoosh, 0.5), at(_twang(120.0, 0.7, 0.6, 0.9), 0.5), at(land, 1.05)), P["tail"] + 0.25, 1.3)


def a_hawser(P):  # Hawser's cable lash: a quick swish and a light crack
    return space(mix(_swish(0.1, 700, 3500, 0.7), at(_crack(0.55), 0.08), at(_twang(200.0, 0.15, 0.25), 0.08)), P["tail"], 0.8)


def d_hawser(P):  # Hawser's death: the cable goes slack with a falling twang, the head clunks down and she kneels
    slack = _twang(160.0, 0.9, 0.7, 0.55)
    clunk = mix(_clang(0.5, 1.6, 0.25), at(osc(sweep(100, 45, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.1) * 0.7, 0.35))
    return space(mix(slack, at(clunk, 0.55)), P["tail"] + 0.25, 1.3)


def p_hawser_passive(P):  # Tip Weight: a bright tink when the weighted head lands a tip hit
    return space(mix(_tink(2800.0, 1.0, 0.3), at(_tink(4200.0, 0.4, 0.2), 0.02)), 0.15, 0.6)


PROFILES.update({"hawser": dict(pitch=1.0, wave="tri", band=(500, 7000), grit=0, tail=0.22, motif=m_cable, mg=0.7)})
OWN_ABILITIES["hawser"] = {"Q": (k_hawser_whipcrack, 0.7), "W": (k_hawser_snag, 0.7), "E": (k_hawser_belay, 0.9), "R": (k_hawser_hard_over, 1.6)}
OWN_ATTACK["hawser"] = a_hawser
OWN_DEATH["hawser"] = d_hawser
PASSIVES.update({"hawser": {"passive": p_hawser_passive}})


def _links(g=1.0, n=7, rate=0.045, f0=3200.0, d=0.06):
    """A chain rattle: a run of small, slightly detuned steel link clinks."""
    rng = np.random.default_rng(int(f0 + n))
    parts = []
    for k in range(n):
        f = f0 * (0.8 + 0.4 * rng.random())
        m = int(SR * d)
        ring = mix(*[osc(np.full(m, f * r), shape="sine") * perc(m, decay=0.02 / r) * (0.25 / r) for r in (1.0, 1.63)])
        tick = bandpass(noise(0.012), f * 0.5, f * 2.2) * perc(int(SR * 0.012), decay=0.003) * 0.4
        parts.append(at(mix(ring, tick) * (0.6 + 0.4 * rng.random()), rate * k + 0.008 * rng.random()))
    return mix(*parts) * g


def _hiss(d=0.3, g=1.0):
    n = int(SR * d)
    return highpass(noise(d), 3000) * env(n, 0.005, d * 0.3, 0.4, d * 0.5) * 0.25 * g


def m_chain(P, s):  # Coupler: a short chain rattle
    return _links(0.55, 4, 0.04)


def k_coupler_hitch_chain(P, d):  # Hitch Chain: the chain whips out rattling and the claw clacks shut on its target
    whip = _swish(0.25, 350, 2200, 1.1)
    clack = mix(_clang(0.7, 1.8, 0.25), bandpass(noise(0.02), 1800, 7000) * perc(int(SR * 0.02), decay=0.004) * 0.7)
    return space(mix(whip, at(_links(0.8, 8, 0.03), 0.02), at(clack, 0.3), at(_links(0.5, 3, 0.05, 2600.0), 0.34)), P["tail"] + 0.1, 0.9)


def k_coupler_buffer(P, d):  # Buffer: a heavy hydraulic thunk as the buffers slide out, then a pressure hiss
    thunk = mix(osc(sweep(95, 38, 0.45), shape="sine") * perc(int(SR * 0.45), decay=0.16), _clang(0.5, 0.7, 0.35))
    slide = lp2(osc(sweep(70, 140, 0.18), shape="saw") * env(int(SR * 0.18), 0.01, 0.08, 0.5, 0.06) * 0.25, 900)
    return space(mix(slide, at(thunk, 0.12), at(_hiss(0.45, 1.0), 0.16)), P["tail"] + 0.12, 1.0)


def k_coupler_drawbar(P, d):  # Drawbar: a lunge, the chain snaps taut and the cars slam together
    lunge = _swish(0.22, 250, 1500, 1.2)
    snap = mix(_crack(0.7), _links(0.6, 5, 0.02, 2800.0))
    slam = mix(_clang(0.9, 0.8, 0.45), osc(sweep(110, 40, 0.35), shape="sine") * perc(int(SR * 0.35), decay=0.12) * 0.8)
    return space(mix(lunge, at(snap, 0.2), at(slam, 0.3)), P["tail"] + 0.12, 1.0)


def k_coupler_runaway_train(P, d):  # Runaway Train: a two-tone train horn over rumbling, clacking wheels, then the impact
    n = int(SR * 0.9)
    horn = lp2(mix(osc(np.full(n, 277.0), shape="saw"), osc(np.full(n, 349.0), shape="saw"), osc(np.full(n, 415.0), shape="saw") * 0.7) * env(n, 0.04, 0.2, 0.8, 0.25) * 0.16, 2400)
    rumble = lp2(noise(1.2), 180) * env(int(SR * 1.2), 0.1, 0.3, 0.9, 0.3) * 1.4
    clack = mix(*[at(_clang(0.35, 1.3, 0.12), 0.25 + 0.14 * k) for k in range(7)])
    hit = mix(_clang(1.0, 0.7, 0.5), osc(sweep(120, 35, 0.45), shape="sine") * perc(int(SR * 0.45), decay=0.14), _links(0.7, 6, 0.03))
    return space(mix(horn, rumble, clack, at(hit, 1.2)), P["tail"] + 0.25, 1.3)


def a_coupler(P):  # Coupler's claw swing: a heavy whoosh and an iron knuckle clank
    return space(mix(_swish(0.12, 300, 1600, 0.8), at(_clang(0.6, 1.4, 0.22), 0.09), at(_links(0.3, 3, 0.03), 0.1)), P["tail"], 0.8)


def d_coupler(P):  # Coupler's death: the chains drop in a heap and the engine sputters to a stall
    n = int(SR * 1.1)
    t = np.arange(n) / SR
    rate = 14.0 * np.exp(-t * 1.6)
    engine = lp2(osc(sweep(80, 30, 1.1), shape="saw") * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(rate) / SR))) * env(n, 0.01, 0.3, 0.6, 0.4) * 0.35, 700)
    drop = mix(_links(0.9, 10, 0.035, 2600.0), at(_clang(0.7, 0.9, 0.4), 0.4))
    return space(mix(engine, at(drop, 0.15)), P["tail"] + 0.25, 1.3)


def p_coupler_passive(P):  # Slack: a sharp chain rattle when crowd control jumps along a link
    return space(mix(_links(0.9, 5, 0.025, 3600.0), at(_tink(2200.0, 0.35, 0.25), 0.1)), 0.15, 0.6)


PROFILES.update({"coupler": dict(pitch=0.85, wave="saw", band=(120, 5000), grit=0.1, tail=0.24, motif=m_chain, mg=0.7)})
OWN_ABILITIES["coupler"] = {"Q": (k_coupler_hitch_chain, 0.7), "W": (k_coupler_buffer, 0.8), "E": (k_coupler_drawbar, 0.9), "R": (k_coupler_runaway_train, 1.6)}
OWN_ATTACK["coupler"] = a_coupler
OWN_DEATH["coupler"] = d_coupler
PASSIVES.update({"coupler": {"passive": p_coupler_passive}})
# ---- Geyser (Drifter ice-moon crawler, knock-up Engage): ice crust creaks
# and cracks, steam hisses and bursts, a deep moon rumble under the eruptions,
# and a skitter of six legs. Kept in one block.

def _ice_crack(d=0.5, g=1.0, f0=3800.0):
    """Ice splitting: a run of bright crackles that thins out, over a low creak."""
    n = int(SR * d)
    rng = np.random.default_rng(int(f0) + int(d * 1000))
    out = np.zeros(n)
    t = 0.0
    while t < d * 0.85:
        k = int(SR * t)
        m = int(SR * 0.012)
        if k + m < n:
            out[k:k + m] += bandpass(noise(0.012), f0 * 0.5, min(f0 * 2.6, 15000)) * perc(m, decay=0.003) * rng.uniform(0.4, 1.0)
        t += rng.uniform(0.008, 0.03) * (1 + 3 * t / d)
    creak = bandpass(noise(d), 180, 600) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * np.arange(n) / SR)) ** 4 * env(n, 0.02, 0.1, 0.6, d * 0.3) * 0.35
    return mix(out * 0.8, creak) * g


def _hiss(d=0.6, g=1.0, lo=2500.0, hi=9000.0, a=0.02):
    """Steam escaping a vent: bright filtered noise with a soft attack."""
    n = int(SR * d)
    return bandpass(noise(d), lo, hi) * env(n, a, d * 0.3, 0.6, d * 0.4) * 0.45 * g


def _steam_burst(g=1.0, d=0.45):
    """A geyser eruption: a dull boom with a white steam blast on top."""
    boom = osc(sweep(95, 38, d), shape="sine") * perc(int(SR * d), decay=0.14) * 0.9
    blast = bandpass(noise(d), sweep(600, 2400, d), sweep(4000, 11000, d)) * env(int(SR * d), 0.005, 0.08, 0.5, d * 0.5) * 0.55
    return mix(boom, blast) * g


def _rumble(d=1.2, g=1.0, f=42.0):
    """The ice moon's deep groan under the ground."""
    n = int(SR * d)
    t = np.arange(n) / SR
    tone = osc(np.full(n, f), shape="sine") * (0.6 + 0.4 * np.sin(2 * np.pi * 3.1 * t)) * 0.6
    grit = lp2(noise(d), 220) * 0.6
    return mix(tone, grit) * env(n, d * 0.25, d * 0.3, 0.7, d * 0.3) * g


def m_steam(P, s):  # Geyser: a short vent puff
    return _hiss(0.16, 0.5 * s, 3000, 9000, 0.004)


def k_geyser_crackline(P, d):  # Crackline: a long ice crack runs along the line, then a hiss-boom
    return space(mix(at(osc(sweep(80, 45, 0.2), shape="sine") * perc(int(SR * 0.2), decay=0.07) * 0.8, 0.0), at(_ice_crack(0.9, 1.0, 3600.0), 0.03), at(_hiss(0.35, 0.8, 2000, 8000, 0.08), 0.75), at(_steam_burst(1.0, 0.5), 1.0)), P["tail"] + 0.15, 1.0)


def k_geyser_steam_mantle(P, d):  # Steam Mantle: vents open with a clunk and a long kettle hiss wraps him
    n = int(SR * 1.0)
    t = np.arange(n) / SR
    kettle = osc(np.full(n, 2200.0) * (1 + 0.01 * np.sin(2 * np.pi * 5 * t)), shape="sine") * env(n, 0.3, 0.2, 0.7, 0.3) * 0.08
    return space(mix(_clang(0.35, 0.8, 0.2), at(_hiss(1.0, 1.1, 1800, 9000, 0.06), 0.04), at(kettle, 0.1)), P["tail"] + 0.1, 0.9)


def k_geyser_blowhole(P, d):  # Blowhole: a jet roar lifts him, then a crunching landing on the ice
    roar = bandpass(noise(0.7), sweep(300, 1400, 0.7), sweep(2500, 7000, 0.7)) * env(int(SR * 0.7), 0.02, 0.2, 0.7, 0.25) * 0.6
    crunch = mix(osc(sweep(110, 40, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.1) * 0.9, _ice_crack(0.25, 0.8, 4500.0))
    return space(mix(roar, at(crunch, 0.75)), P["tail"] + 0.15, 1.0)


def k_geyser_cryovolcano(P, d):  # Cryovolcano: a deep rumble, then three rising booms as the rings erupt
    out = [_rumble(1.9, 0.9, 38.0), at(_ice_crack(0.5, 0.6, 3000.0), 0.05)]
    for i, t in enumerate((0.5, 1.0, 1.5)):
        out.append(at(_steam_burst(0.75 + 0.15 * i, 0.5) , t))
        out.append(at(osc(sweep(70 + 25 * i, 35 + 10 * i, 0.4), shape="sine") * perc(int(SR * 0.4), decay=0.12) * (0.5 + 0.2 * i), t))
    return space(mix(*out), P["tail"] + 0.3, 1.4)


def a_geyser(P):  # Geyser's leg stab: a quick icy chop with a puff from a vent
    stab = mix(bandpass(noise(0.05), 1500, 7000) * perc(int(SR * 0.05), decay=0.012) * 0.8, osc(sweep(160, 70, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.04) * 0.6)
    return space(mix(stab, at(_hiss(0.12, 0.35, 3500, 9000, 0.003), 0.03)), P["tail"], 0.8)


def d_geyser(P):  # Geyser's death: the vents sigh out, the cracks go dark and he freezes solid with a creak
    sigh = _hiss(1.1, 0.9, sweep(2500, 600, 1.1), sweep(9000, 2500, 1.1), 0.02)
    freeze = mix(_ice_crack(0.7, 0.9, 5000.0), osc(sweep(90, 35, 0.6), shape="sine") * perc(int(SR * 0.6), decay=0.2) * 0.6)
    return space(mix(sigh, at(freeze, 0.7)), P["tail"] + 0.3, 1.3)


def p_geyser_passive(P):  # Thin Crust: an ice creak, then a small steam burst
    return space(mix(_ice_crack(0.35, 0.7, 4200.0), at(_steam_burst(0.7, 0.35), 0.3)), 0.18, 0.7)


PROFILES.update({"geyser": dict(pitch=0.8, wave="sine", band=(200, 9000), grit=0, tail=0.24, motif=m_steam, mg=0.6)})
OWN_ABILITIES["geyser"] = {"Q": (k_geyser_crackline, 0.8), "W": (k_geyser_steam_mantle, 0.8), "E": (k_geyser_blowhole, 0.9), "R": (k_geyser_cryovolcano, 1.6)}
OWN_ATTACK["geyser"] = a_geyser
OWN_DEATH["geyser"] = d_geyser
def p_geyser_crack(P):  # A Thin Crust crack opening (the warning): a soft ice creak and a hiss
    return space(mix(_ice_crack(0.45, 0.5, 3400.0), at(_hiss(0.4, 0.35, 3000, 9000, 0.1), 0.1)), 0.12, 0.6)


PASSIVES.update({"geyser": {"passive": p_geyser_passive, "passive_crack": p_geyser_crack}})
QUIET["geyser_passive_crack"] = 0.5


# ---- Sharkbite (Corsa repo robot) and Jarvis (his burrowing robo-shark):
# a sonar ping that speeds up as the Shark Bar fills, a whistling javelin,
# servo hops, and for Jarvis hydraulic jaws, red plasma-teeth crackle, a
# drilling rumble underground and a ground-breaking breach. Bespoke (two
# forms, like Zerus): sharkbite_<q|w|e|r|cq|cw|ce|cr|attack|attack_jarvis|
# death|passive|surface|dive|execute>.wav.

def _sb_ping(f=1350.0, d=0.35, g=1.0):
    n = int(SR * d)
    return echo(osc(sweep(f, f * 0.94, d), shape="sine") * perc(n, decay=0.06) * 0.6 * g, 0.09, 0.3, 0.35, 3)


def _sb_jaw(g=1.0):  # hydraulic jaws slamming shut on plasma teeth
    return mix(_clang(0.8 * g, 0.75, 0.3), _crunch(0.22) * 0.7 * g, at(_crackle(0.25, 10, 2500, 9000, 0.35 * g), 0.02),
               osc(sweep(140, 45, 0.3), shape="sine") * perc(int(SR * 0.3), decay=0.09) * 0.7 * g)


def sb_q(P):  # Javelin of Jarvis: a whistling throw and a hard thunk
    whistle = osc(sweep(2400, 1500, 0.35), shape="sine") * env(int(SR * 0.35), 0.02, 0.1, 0.6, 0.12) * 0.12
    thunk = mix(_thump(240, 80, 0.22, 0.06), _tink(2100.0, 0.4, 0.2))
    return space(mix(_swish(0.3, 600, 3400, 1.0), whistle, at(thunk, 0.32)), P["tail"], 0.9)


def sb_w(P):  # Circling: a water-like swirl closing in and a quiet click
    return space(mix(_wave(0.65, 250, 1800, 0.5), at(_tink(3200.0, 0.25, 0.12), 0.5), _sb_ping(900.0, 0.4, 0.4)), P["tail"] + 0.1, 1.1)


def sb_e(P):  # Fin Hop: a springy servo hop and a light landing clank
    n = int(SR * 0.16)
    spring = osc(sweep(260, 950, 0.16), shape="tri") * env(n, 0.005, 0.06, 0.4, 0.06) * 0.35
    return space(mix(spring, _swish(0.18, 700, 2600, 0.6), at(_clang(0.45, 1.6, 0.2), 0.3), at(_air(0.15, 400, 2000) * 0.3, 0.3)), P["tail"], 0.8)


def sb_r(P):  # Blood Trail: a heavy wind-up throw, barbed hiss, a hunting-horn sting
    return space(mix(_swish(0.45, 300, 2600, 1.3), at(_hiss(0.45, 0.6), 0.22), _horn(0.6, 196.0, 0.5),
                     at(_horn(0.5, 294.0, 0.35), 0.18), at(_thump(200, 60, 0.3, 0.08), 0.45)), P["tail"] + 0.2, 1.2)


def sb_cq(P):  # Chomp: a lunge and a hydraulic jaw snap
    return space(mix(_swish(0.2, 200, 1400, 1.0), at(_sb_jaw(1.0), 0.14)), P["tail"], 0.9)


def sb_cw(P):  # Thrash: the hull whips round twice and a shield hums on
    hum = osc(np.full(int(SR * 0.5), 196.0), shape="tri") * env(int(SR * 0.5), 0.05, 0.1, 0.6, 0.25) * 0.18
    return space(mix(_swish(0.25, 250, 1800, 1.1), at(_swish(0.25, 300, 2200, 1.0), 0.18), at(_clang(0.6, 0.6, 0.3), 0.32), at(hum, 0.25)), P["tail"] + 0.1, 1.0)


def sb_ce(P):  # Deep Dive: drilling rumble underground, then the breach crash
    drill = mix(_rumble(0.65, 0.9, 48.0), _whir(0.6, 140, 420, 0.6))
    breach = mix(_crunch(0.35, 400, 4000), _thump(170, 45, 0.45, 0.14), at(_wave(0.5, 300, 2400, 0.5), 0.03))
    return space(mix(drill, at(breach, 0.55)), P["tail"] + 0.2, 1.2)


def sb_cr(P):  # Last Bite: clamp, grinding plasma teeth, a heavy crunch
    grind = mix(_whir(0.4, 90, 160, 0.7), _crackle(0.4, 22, 2000, 8000, 0.4))
    return space(mix(_sb_jaw(0.9), at(grind, 0.12), at(_sb_jaw(1.3), 0.55), at(_thump(120, 35, 0.5, 0.16), 0.56)), P["tail"] + 0.25, 1.3)


def sb_attack(P):  # Sharkbite's javelin jab
    return space(mix(_swish(0.1, 900, 3800, 0.7), at(_tink(2600.0, 0.35, 0.15), 0.07)), P["tail"], 0.7)


def sb_attack_jarvis(P):  # Jarvis's bite
    return space(mix(_swish(0.1, 200, 1200, 0.6), at(_sb_jaw(0.6), 0.06)), P["tail"], 0.8)


def sb_death(P):  # the visor teeth power down; the javelin clatters to the floor
    n = int(SR * 0.9)
    down = osc(sweep(900, 90, 0.9), shape="tri") * env(n, 0.01, 0.2, 0.5, 0.4) * 0.3
    return space(mix(down, at(_clang(0.6, 1.3, 0.3), 0.45), at(_clang(0.4, 1.7, 0.2), 0.58), at(_thump(140, 50, 0.3, 0.1), 0.5)), P["tail"] + 0.2, 1.2)


def sb_passive(P):  # Shark Bar at 70+: the sonar ping, twice and faster
    return space(mix(_sb_ping(1350.0, 0.3, 0.8), at(_sb_ping(1500.0, 0.3, 0.8), 0.16)), 0.15, 0.6)


def sb_surface(P):  # Jarvis breaches: ground breaking, a splash of gravity wake, a metal roar
    n = int(SR * 0.7)
    roar = lp2(osc(sweep(70, 140, 0.7), shape="saw") * env(n, 0.05, 0.2, 0.7, 0.3) * 0.35, 900)
    return space(mix(_rumble(0.5, 0.8, 50.0), at(_crunch(0.4, 300, 4500), 0.2), at(_wave(0.6, 250, 2200, 0.6), 0.22), at(roar, 0.25)), P["tail"] + 0.25, 1.3)


def sb_dive(P):  # Jarvis dives away underground
    return space(mix(_whir(0.5, 380, 90, 0.7), at(_wave(0.45, 200, 1600, 0.5), 0.05), at(_rumble(0.5, 0.6, 44.0), 0.15)), P["tail"] + 0.2, 1.1)


def sb_execute(P):  # Last Bite executes: a sharp metal snap and a bright ring
    return space(mix(_crack(1.0), at(_tink(3800.0, 0.6, 0.4), 0.02), at(_sb_jaw(0.7), 0.0)), 0.2, 0.8)


BESPOKE_PROFILES["sharkbite"] = dict(pitch=1.0, wave="tri", band=(300, 7000), grit=0, tail=0.22)
BESPOKE["sharkbite"] = {"q": sb_q, "w": sb_w, "e": sb_e, "r": sb_r, "cq": sb_cq, "cw": sb_cw, "ce": sb_ce, "cr": sb_cr,
                        "attack": sb_attack, "attack_jarvis": sb_attack_jarvis, "death": sb_death,
                        "passive": sb_passive, "surface": sb_surface, "dive": sb_dive, "execute": sb_execute}
QUIET["sharkbite_passive"] = 0.6

# ---- Batch of five (12/15): Sapper (demolition charges and a breaching hammer),
# Gemini (two pilots: a gold blade and a blue launcher), Airlock (pressure
# hatches, vacuum hiss, klaxon), Launchpad (rocket exhaust and countdown
# beeps) and Flyby (Doppler whooshes and orbital ring thrusters).

def _boom(g=1.0, d=0.6, f0=120.0):
    """A blast: low thump with a noisy crack on top."""
    thump = osc(sweep(f0, 32, d), shape="sine") * perc(int(SR * d), decay=d * 0.3) * 1.0
    crack = bandpass(noise(d * 0.6), 400, 6000) * env(int(SR * d * 0.6), 0.002, 0.05, 0.3, d * 0.3) * 0.7
    return mix(thump, crack) * g


def _beeps(n=3, f=1800.0, gap=0.16, accel=1.0, g=0.5):
    """A run of short warning beeps; accel < 1 speeds them up."""
    out, t = [], 0.0
    for k in range(n):
        m = int(SR * 0.06)
        out.append(at(osc(np.full(m, f), shape="square") * env(m, 0.002, 0.02, 0.6, 0.02) * 0.25 * g, t))
        t += gap * (accel ** k)
    return mix(*out)


def _jet(d=0.6, g=1.0, lo=300.0, hi=4000.0):
    """Rocket exhaust: a shaped roar of noise."""
    n = int(SR * d)
    return bandpass(noise(d), lo, hi) * env(n, 0.03, d * 0.3, 0.7, d * 0.4) * 0.6 * g


def _doppler(d=0.5, f0=900.0, f1=300.0, g=1.0):
    """A whoosh whose pitch drops as it passes."""
    n = int(SR * d)
    tone = osc(sweep(f0, f1, d), shape="saw") * env(n, d * 0.4, d * 0.2, 0.3, d * 0.3) * 0.12
    air = bandpass(noise(d), sweep(f0 * 1.5, f1 * 1.5, d), sweep(f0 * 6, f1 * 6, d)) * env(n, d * 0.4, d * 0.2, 0.3, d * 0.3) * 0.5
    return mix(tone, air) * g


def m_fuse(P, s):  # Sapper: a sputtering fuse
    return bandpass(noise(0.14), 2500, 9000) * perc(int(SR * 0.14), decay=0.05) * 0.25 * s


def k_sapper_shaped_charge(P, d):  # Shaped Charge: the hammer slams, two beeps, then a sharp blast
    slam = mix(_clang(0.8, 0.9, 0.3), osc(sweep(140, 60, 0.2), shape="sine") * perc(int(SR * 0.2), decay=0.06) * 0.7)
    return space(mix(slam, at(_beeps(2, 2000.0, 0.22), 0.25), at(_boom(1.0, 0.55, 150.0), 0.75)), P["tail"] + 0.12, 1.0)


def k_sapper_blast_jump(P, d):  # Blast Jump: a pop under his boots, a whoosh up, a thud on landing
    pop = _boom(0.7, 0.3, 180.0)
    return space(mix(pop, at(_swish(0.4, 300, 2200, 1.0), 0.05), at(_thump(120, 40, 0.3, 0.1), 0.55)), P["tail"] + 0.12, 1.0)


def k_sapper_blast_mat(P, d):  # Blast Mat: a heavy flap as the mat goes up, then a muffled boom outward
    flap = lp2(noise(0.25), 900) * env(int(SR * 0.25), 0.01, 0.08, 0.3, 0.1) * 1.2
    return space(mix(flap, at(_clang(0.4, 0.6, 0.25), 0.05), at(lp2(_boom(1.0, 0.5, 110.0), 1600), 0.45)), P["tail"] + 0.12, 1.0)


def k_sapper_controlled_demolition(P, d):  # Controlled Demolition: countdown beeps speeding up, then a huge blast
    return space(mix(_clang(0.6, 0.8, 0.2), at(_beeps(7, 1700.0, 0.2, 0.82, 0.8), 0.15), at(_boom(1.5, 1.1, 90.0), 1.25), at(_crackle(0.8, 30), 1.3)), P["tail"] + 0.3, 1.4)


def a_sapper(P):  # Sapper's hammer swing: a heavy whoosh and an iron clank
    return space(mix(_swish(0.14, 250, 1400, 0.9), at(_clang(0.8, 0.85, 0.25), 0.11)), P["tail"], 0.8)


def d_sapper(P):  # Sapper's death: the charges fizzle out and the hammer drops
    fizz = mix(*[at(bandpass(noise(0.3), 3000, 9000) * env(int(SR * 0.3), 0.01, 0.1, 0.3, 0.15) * 0.3, 0.12 * k) for k in range(4)])
    return space(mix(fizz, at(_clang(0.9, 0.7, 0.45), 0.6), at(_thump(90, 35, 0.4, 0.15), 0.62)), P["tail"] + 0.25, 1.3)


def p_sapper_passive(P):  # Breaching Hammer: a heavy hammer blow with a hot clang
    return space(mix(_thump(130, 45, 0.3, 0.09), _clang(1.0, 0.95, 0.35), at(_crack(0.5), 0.02)), 0.18, 0.7)


PROFILES.update({"sapper": dict(pitch=0.9, wave="square", band=(90, 6000), grit=0.15, tail=0.22, motif=m_fuse, mg=0.6)})
OWN_ABILITIES["sapper"] = {"Q": (k_sapper_shaped_charge, 0.8), "W": (k_sapper_blast_jump, 0.8), "E": (k_sapper_blast_mat, 0.85), "R": (k_sapper_controlled_demolition, 1.6)}
OWN_ATTACK["sapper"] = a_sapper
OWN_DEATH["sapper"] = d_sapper
PASSIVES.update({"sapper": {"passive": p_sapper_passive}})


def m_chirp(P, s):  # Gemini: a quick two-note radio chirp
    m = int(SR * 0.05)
    return mix(osc(np.full(m, 1500.0), shape="sine") * perc(m, decay=0.02) * 0.15 * s, at(osc(np.full(m, 2000.0), shape="sine") * perc(m, decay=0.02) * 0.15 * s, 0.05))


def k_gemini_splitter(P, d):  # Splitter: a blade zing and a launcher thump together
    zing = osc(sweep(2400, 900, 0.25), shape="saw") * env(int(SR * 0.25), 0.003, 0.08, 0.3, 0.1) * 0.12
    return space(mix(_swish(0.2, 600, 3500, 1.0), zing, at(_thump(160, 60, 0.25, 0.07), 0.05), at(m_chirp(P, 1.0), 0.18)), P["tail"] + 0.1, 0.9)


def k_gemini_rendezvous(P, d):  # Rendezvous: a shield hum swells while a thruster puffs
    n = int(SR * 0.7)
    hum = osc(np.full(n, 220.0), shape="tri") * env(n, 0.08, 0.2, 0.6, 0.25) * 0.25
    puff = bandpass(noise(0.2), 800, 5000) * perc(int(SR * 0.2), decay=0.06) * 0.6
    return space(mix(hum, puff, at(_tink(2600.0, 0.4, 0.3), 0.1)), P["tail"] + 0.12, 0.9)


def k_gemini_crossover(P, d):  # Crossover: the lance latches with a click and a rising chime
    click = mix(_clang(0.5, 1.6, 0.12), bandpass(noise(0.02), 2000, 8000) * perc(int(SR * 0.02), decay=0.004) * 0.6)
    chime = mix(at(_tink(1800.0, 0.5, 0.4), 0.06), at(_tink(2700.0, 0.5, 0.4), 0.13))
    return space(mix(click, chime), P["tail"], 0.8)


def k_gemini_undock(P, d):  # Undock: clamps let go one by one, a long hiss, two chimes apart
    clamps = mix(*[at(_clang(0.55, 1.2 - 0.1 * k, 0.18), 0.12 * k) for k in range(3)])
    hiss = highpass(noise(0.9), 2500) * env(int(SR * 0.9), 0.02, 0.3, 0.5, 0.4) * 0.3
    return space(mix(clamps, at(hiss, 0.3), at(_tink(1600.0, 0.6, 0.5), 0.9), at(_tink(2400.0, 0.6, 0.5), 1.05)), P["tail"] + 0.25, 1.3)


def a_gemini(P):  # Gemini's attack: a lance stab with a radio click
    return space(mix(_swish(0.1, 700, 3500, 0.8), at(_clang(0.4, 1.5, 0.12), 0.07)), P["tail"], 0.8)


def d_gemini(P):  # Gemini's death: the helmets' radios fade into static, the suit powers down
    n = int(SR * 1.1)
    static = bandpass(noise(1.1), 1200, 5000) * env(n, 0.02, 0.4, 0.4, 0.5) * 0.25
    down = osc(sweep(440, 80, 1.0), shape="sine") * env(int(SR * 1.0), 0.01, 0.4, 0.5, 0.4) * 0.3
    return space(mix(static, down, at(m_chirp(P, 1.0), 0.05)), P["tail"] + 0.25, 1.3)


def p_gemini_passive(P):  # Co-Pilot: the other pilot's quick strike after a radio chirp
    return space(mix(m_chirp(P, 1.5), at(_swish(0.1, 900, 4000, 0.7), 0.08), at(_clang(0.4, 1.4, 0.1), 0.14)), 0.15, 0.6)


PROFILES.update({"gemini": dict(pitch=1.1, wave="tri", band=(160, 8000), grit=0, tail=0.22, motif=m_chirp, mg=0.5)})
OWN_ABILITIES["gemini"] = {"Q": (k_gemini_splitter, 0.75), "W": (k_gemini_rendezvous, 0.75), "E": (k_gemini_crossover, 0.6), "R": (k_gemini_undock, 1.5)}
OWN_ATTACK["gemini"] = a_gemini
OWN_DEATH["gemini"] = d_gemini
PASSIVES.update({"gemini": {"passive": p_gemini_passive}})


def m_vent(P, s):  # Airlock: a short pressure hiss
    return highpass(noise(0.12), 3500) * perc(int(SR * 0.12), decay=0.05) * 0.2 * s


def k_airlock_pressure_cut(P, d):  # Pressure Cut: a hiss and a cold slice
    return space(mix(m_vent(P, 2.0), at(_swish(0.16, 1200, 6000, 1.0), 0.03), at(_tink(4200.0, 0.4, 0.25), 0.1)), P["tail"] + 0.08, 0.8)


def k_airlock_overpressure(P, d):  # Overpressure: the door ring spins up, then a decompression bang
    spin = osc(sweep(300, 900, 0.25), shape="saw") * env(int(SR * 0.25), 0.02, 0.1, 0.6, 0.05) * 0.1
    bang = mix(_boom(1.0, 0.45, 140.0), highpass(noise(0.5), 2000) * env(int(SR * 0.5), 0.002, 0.1, 0.4, 0.3) * 0.5)
    return space(mix(spin, at(bang, 0.25)), P["tail"] + 0.15, 1.0)


def k_airlock_vent_drag(P, d):  # Vent Drag: a sucking whoosh pulling through the hatch
    n = int(SR * 0.5)
    suck = bandpass(noise(0.5), sweep(4000, 600, 0.5), sweep(9000, 2000, 0.5)) * env(n, 0.25, 0.1, 0.4, 0.1) * 0.6
    return space(mix(suck, at(_clang(0.5, 1.1, 0.2), 0.42)), P["tail"] + 0.1, 0.9)


def k_airlock_outer_door(P, d):  # Outer Door: two klaxon whoops and a heavy door seal
    n = int(SR * 0.4)
    whoop = lambda: osc(sweep(500, 900, 0.4, "lin"), shape="square") * env(n, 0.02, 0.1, 0.8, 0.1) * 0.12
    seal = mix(_clang(1.2, 0.6, 0.6), _thump(90, 30, 0.6, 0.2), at(highpass(noise(0.6), 2500) * env(int(SR * 0.6), 0.002, 0.2, 0.3, 0.3) * 0.4, 0.05))
    return space(mix(lp2(whoop(), 3000), at(lp2(whoop(), 3000), 0.45), at(seal, 0.9)), P["tail"] + 0.3, 1.4)


def a_airlock(P):  # Airlock's blade attack: a thin cold slash
    return space(mix(_swish(0.1, 1500, 7000, 0.8), at(_tink(3800.0, 0.3, 0.18), 0.06)), P["tail"], 0.8)


def d_airlock(P):  # Airlock's death: the door ring opens with a long vent and the servos die
    vent = highpass(noise(1.0), 1500) * env(int(SR * 1.0), 0.05, 0.3, 0.6, 0.5) * 0.35
    servo = osc(sweep(600, 90, 0.9), shape="saw") * env(int(SR * 0.9), 0.01, 0.3, 0.5, 0.4) * 0.08
    return space(mix(_clang(0.7, 0.8, 0.3), at(vent, 0.1), at(servo, 0.3)), P["tail"] + 0.25, 1.3)


def p_airlock_passive(P):  # Cut Off: a low pressure tone on the isolated target
    n = int(SR * 0.5)
    return space(mix(osc(np.full(n, 110.0), shape="sine") * env(n, 0.05, 0.15, 0.6, 0.2) * 0.4, m_vent(P, 1.0)), 0.18, 0.7)


PROFILES.update({"airlock": dict(pitch=1.05, wave="fm", band=(200, 10000), grit=0, tail=0.25, motif=m_vent, mg=0.6)})
OWN_ABILITIES["airlock"] = {"Q": (k_airlock_pressure_cut, 0.7), "W": (k_airlock_overpressure, 0.85), "E": (k_airlock_vent_drag, 0.8), "R": (k_airlock_outer_door, 1.6)}
OWN_ATTACK["airlock"] = a_airlock
OWN_DEATH["airlock"] = d_airlock
PASSIVES.update({"airlock": {"passive": p_airlock_passive}})
QUIET["airlock_passive"] = 0.55


def m_exhaust(P, s):  # Launchpad: a short vent of exhaust
    return _jet(0.15, 0.4 * s, 300, 3000)


def k_launchpad_flame_trench(P, d):  # Flame Trench: a roaring burst of exhaust
    return space(mix(_jet(0.7, 1.3, 200, 3500), at(_crackle(0.5, 20), 0.1), _thump(90, 40, 0.25, 0.08)), P["tail"] + 0.12, 1.0)


def k_launchpad_pad_down(P, d):  # Pad Down: a clamp clank and a ready beep
    return space(mix(_clang(0.9, 0.7, 0.3), _thump(110, 45, 0.25, 0.08), at(_beeps(1, 1400.0, 0.1, 1.0, 0.9), 0.25)), P["tail"] + 0.1, 0.9)


def k_launchpad_ignition(P, d):  # Ignition: an ignition roar, then a landing boom
    return space(mix(_jet(0.6, 1.4, 150, 4000), at(_boom(1.0, 0.5, 110.0), 0.55)), P["tail"] + 0.15, 1.0)


def k_launchpad_go_for_launch(P, d):  # Go For Launch: three countdown beeps, then a liftoff roar
    return space(mix(_beeps(3, 1000.0, 0.33, 1.0, 1.0), at(osc(np.full(int(SR * 0.25), 2000.0), shape="square") * env(int(SR * 0.25), 0.002, 0.05, 0.7, 0.05) * 0.2, 1.0), at(_jet(1.4, 1.6, 80, 3000), 1.0), at(_rumble(1.4, 0.8, 40.0), 1.0)), P["tail"] + 0.3, 1.4)


def a_launchpad(P):  # Launchpad's stomp: a hydraulic hiss and a heavy foot
    return space(mix(at(_thump(100, 38, 0.3, 0.1), 0.06), highpass(noise(0.1), 2500) * perc(int(SR * 0.1), decay=0.03) * 0.3), P["tail"], 0.8)


def d_launchpad(P):  # Launchpad's death: the legs fold with hydraulic sighs and the vents go dark
    sighs = mix(*[at(highpass(noise(0.3), 1500) * env(int(SR * 0.3), 0.01, 0.1, 0.4, 0.15) * 0.35, 0.18 * k) for k in range(4)])
    return space(mix(sighs, at(_clang(1.0, 0.55, 0.5), 0.7), at(_thump(80, 30, 0.5, 0.2), 0.72)), P["tail"] + 0.25, 1.3)


def p_launchpad_passive(P):  # Clear The Pad: a landing thud with a chime
    return space(mix(_thump(110, 40, 0.25, 0.08), at(_tink(1800.0, 0.5, 0.35), 0.05)), 0.15, 0.6)


PROFILES.update({"launchpad": dict(pitch=0.8, wave="saw", band=(70, 5000), grit=0.1, tail=0.26, motif=m_exhaust, mg=0.6)})
OWN_ABILITIES["launchpad"] = {"Q": (k_launchpad_flame_trench, 0.8), "W": (k_launchpad_pad_down, 0.7), "E": (k_launchpad_ignition, 0.9), "R": (k_launchpad_go_for_launch, 1.6)}
OWN_ATTACK["launchpad"] = a_launchpad
OWN_DEATH["launchpad"] = d_launchpad
PASSIVES.update({"launchpad": {"passive": p_launchpad_passive}})


def m_rings(P, s):  # Flyby: a quick spin-up of her waist rings
    m = int(SR * 0.12)
    return osc(sweep(600, 1400, 0.12), shape="sine") * env(m, 0.01, 0.04, 0.4, 0.05) * 0.12 * s


def k_flyby_close_pass(P, d):  # Close Pass: a sharp Doppler whoosh and a hit
    return space(mix(_doppler(0.35, 1400.0, 400.0, 1.1), at(_thump(150, 60, 0.15, 0.04), 0.17)), P["tail"] + 0.1, 0.9)


def k_flyby_delta_v(P, d):  # Delta-V: her thrusters spool up and hold
    n = int(SR * 0.8)
    spool = osc(sweep(200, 1200, 0.8), shape="saw") * env(n, 0.05, 0.3, 0.6, 0.3) * 0.12
    return space(mix(lp2(spool, 4000), _jet(0.8, 0.5, 1000, 6000), m_rings(P, 1.5)), P["tail"] + 0.1, 0.9)


def k_flyby_retroburn(P, d):  # Retroburn: a retro-thruster pop and a shield shimmer
    return space(mix(_boom(0.5, 0.25, 220.0), _doppler(0.3, 600.0, 1200.0, 0.7), at(_tink(3000.0, 0.5, 0.4), 0.12)), P["tail"] + 0.1, 0.9)


def k_flyby_escape_velocity(P, d):  # Escape Velocity: a rising orbit whoosh, a heavy kick, a far impact
    rise = _doppler(0.6, 400.0, 1600.0, 1.0)
    kick = mix(_thump(140, 45, 0.3, 0.09), _crack(0.9))
    return space(mix(rise, at(kick, 0.55), at(_doppler(0.5, 1200.0, 300.0, 0.8), 0.6), at(_boom(0.9, 0.5, 100.0), 1.05)), P["tail"] + 0.25, 1.3)


def a_flyby(P):  # Flyby's kick: a light whoosh and a snap
    return space(mix(_swish(0.1, 500, 3000, 0.8), at(_thump(170, 70, 0.1, 0.03), 0.07)), P["tail"], 0.8)


def d_flyby(P):  # Flyby's death: the rings wind down and she drifts away
    n = int(SR * 1.2)
    wind = osc(sweep(900, 120, 1.2), shape="sine") * env(n, 0.01, 0.4, 0.5, 0.5) * 0.25
    return space(mix(wind, _doppler(1.0, 800.0, 200.0, 0.5)), P["tail"] + 0.3, 1.3)


def p_flyby_passive(P):  # Gravity Assist: a Doppler whoosh as she steals speed
    return space(mix(_doppler(0.4, 1600.0, 500.0, 1.0), m_rings(P, 1.0)), 0.15, 0.6)


PROFILES.update({"flyby": dict(pitch=1.15, wave="sine", band=(180, 9000), grit=0, tail=0.22, motif=m_rings, mg=0.5)})
OWN_ABILITIES["flyby"] = {"Q": (k_flyby_close_pass, 0.75), "W": (k_flyby_delta_v, 0.7), "E": (k_flyby_retroburn, 0.75), "R": (k_flyby_escape_velocity, 1.5)}
OWN_ATTACK["flyby"] = a_flyby
OWN_DEATH["flyby"] = d_flyby
PASSIVES.update({"flyby": {"passive": p_flyby_passive}})


def read_wav(path):
    import wave
    with wave.open(path, "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(float) / 32768


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx", "champions")
    os.makedirs(out, exist_ok=True)
    # SLOTS=q,r,passive limits a run to those files (passive = every passive
    # sound), so a kit change leaves the champion's other sounds untouched.
    slots = set(filter(None, os.environ.get("SLOTS", "").split(",")))
    want = lambda name: not slots or name in slots
    # Every ability cast also carries a layer voiced from its VFX recipe
    # (cast flash, projectile head, ground pattern, hue), so it sounds the way
    # it looks and no two abilities sound alike (tools/sfx_gen/vfx_voice.py).
    recipes = vfx_voice.load_recipes(root)
    # Sounds remade for the new look belong to their kit (build.py) now.
    done = build.owned()

    def write(path, *a):
        if "champions/" + os.path.basename(path)[:-4] not in done:
            synth.write(path, *a)

    for cid, P in PROFILES.items():
        if only and cid not in only:
            continue
        kit, ranged = read_kit(root, cid)
        for key in "QWER":
            if want(key.lower()):
                x = ability(P, kit.get(key, "skillshot"), key == "R", OWN_ABILITIES.get(cid, {}).get(key))
                write(os.path.join(out, f"{cid}_{key.lower()}.wav"), vfx_voice.voice(x, recipes.get(f"{cid}:{key}"), key == "R", f"{cid}:{key}"))
        if want("attack"):
            write(os.path.join(out, f"{cid}_attack.wav"), OWN_ATTACK[cid](P) if cid in OWN_ATTACK else attack(P, ranged))
        if want("death"):
            write(os.path.join(out, f"{cid}_death.wav"), (OWN_DEATH.get(cid) or OWN_DEATHS.get(cid, death))(P))
        if want("passive"):
            for name, fn in PASSIVES.get(cid, {}).items():
                write(os.path.join(out, f"{cid}_{name}.wav"), fn(P), QUIET.get(f"{cid}_{name}", 0.89))
        print("wrote", cid, kit, "ranged" if ranged else "melee")
    for cid, sounds in BESPOKE.items():
        if only and cid not in only:
            continue
        P = BESPOKE_PROFILES[cid]
        for name, fn in sounds.items():
            # Extra sounds (r_pop, passive_off...) count as "passive" for SLOTS.
            # A cast also runs for its base slot (SLOTS=q covers cq, r covers
            # r1 and r_condense); only non-casts count as "passive".
            ck = cast_key(cid, name)
            if want(name) or (ck and want(ck[1])) or (not ck and name not in SLOTS and want("passive")):
                x = fn(P)
                if ck:
                    x = vfx_voice.voice(x, recipes.get(ck[0]), ck[1] == "r", ck[0])
                write(os.path.join(out, f"{cid}_{name}.wav"), x, QUIET.get(f"{cid}_{name}", 0.89))
        print("wrote", cid, "(bespoke)", ", ".join(sounds))
    # Voyagers whose casts were made outside this script (Truss): their dry
    # casts live in tools/sfx_gen/source/<id>_<slot>.wav and only get the
    # VFX layer here, so a re-run never stacks a second layer.
    src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "source")
    for f in sorted(os.listdir(src)) if os.path.isdir(src) else []:
        cid, _, slot = f[:-4].rpartition("_")
        if not f.endswith(".wav") or slot not in VOICED_SLOTS or (only and cid not in only) or not want(slot):
            continue
        x = read_wav(os.path.join(src, f))
        key = f"{cid}:{slot.upper()}"
        write(os.path.join(out, f), vfx_voice.voice(x, recipes.get(key), slot.endswith("r"), key))
        print("wrote", cid, slot, "(source + VFX layer)")


if __name__ == "__main__":
    main()
