"""Generate every Ryan's Relay sound effect into audio/sfx/<name>.wav.

Run from anywhere:  python3 tools/sfx_gen/gen.py <repo root> [name ...]
Needs numpy. All sounds are synthesized here from scratch (no samples), in
the neon space style: clean sine and FM tones, filtered noise "plasma",
short digital crunch, and a dark echo tail. Change a recipe below and run
again to retune it; the game picks the new file up on the next import.
"""
import os
import sys
import numpy as np
from synth import *  # noqa: F401,F403

S = {}


def sfx(fn):
    S[fn.__name__] = fn
    return fn


# ------------------------------------------------------------ ability casts
# One cast sound per AbilityData.kind. Ultimates layer `cast_ult` on top.

@sfx
def cast_skillshot():
    d = 0.32
    f = sweep(1900, 420, d)
    zap = fm(f, 1.5, 3.0 * perc(len(f), decay=0.08)) * perc(len(f), decay=0.12)
    hiss = bandpass(noise(d), 2500, 7000) * perc(int(SR * d), decay=0.05) * 0.5
    return space(mix(zap, hiss), 0.18)


@sfx
def cast_dash():
    d = 0.38
    n = int(SR * d)
    whoosh = lp2(noise(d), sweep(600, 5000, d) * np.sin(np.linspace(0, np.pi, n)) + 300)
    whoosh *= np.sin(np.linspace(0, np.pi, n)) ** 1.5
    thr = osc(sweep(90, 220, d), shape="saw") * env(n, 0.02, 0.2, 0.3, 0.12) * 0.25
    return mix(whoosh * 1.4, lp2(thr, 900))


@sfx
def cast_area():
    d = 0.55
    n = int(SR * d)
    rise = fm(sweep(220, 660, d), 2.0, 1.5 * np.linspace(0, 1, n)) * env(n, 0.3, 0.2, 0.0, 0.05)
    hum = osc(110, d, "saw") * env(n, 0.05, 0.4, 0.2, 0.1) * 0.3
    return space(mix(rise, lp2(hum, 700)), 0.25)


@sfx
def cast_empower():
    d = 0.42
    n = int(SR * d)
    charge = osc(sweep(300, 1500, d), shape="square", pw=0.3) * env(n, 0.01, 0.3, 0.2, 0.1)
    charge = lp2(charge, 2500) * 0.6
    ping = osc(1500, 0.2) * perc(int(SR * 0.2), decay=0.06)
    return space(mix(charge, at(ping, 0.32)), 0.2)


@sfx
def cast_shield():
    d = 0.7
    n = int(SR * d)
    chord = sum(osc(f, d, "sine") * (0.7 ** i) for i, f in enumerate([330, 495, 660, 990]))
    shimmer = 1 + 0.25 * np.sin(phase(np.full(n, 11.0)))
    body = chord * shimmer * env(n, 0.02, 0.25, 0.35, 0.35)
    click = highpass(noise(0.03), 3000) * perc(int(SR * 0.03), decay=0.006)
    return space(mix(body, click * 0.6), 0.3)


@sfx
def cast_ally_shield():
    d = 0.75
    n = int(SR * d)
    notes = [392, 587, 784]
    parts = [at(osc(f, 0.5) * env(int(SR * 0.5), 0.01, 0.2, 0.3, 0.25), i * 0.06) for i, f in enumerate(notes)]
    glass = fm(1568, 3.01, 2.0, 0.4) * perc(int(SR * 0.4), decay=0.1) * 0.3
    return space(mix(*parts, at(glass, 0.12)), 0.3)


@sfx
def cast_ally_heal():
    d = 0.9
    parts = []
    for i, f in enumerate([523, 659, 784, 1047]):
        tone = osc(f, 0.5, "tri") * env(int(SR * 0.5), 0.02, 0.2, 0.3, 0.25)
        parts.append(at(tone * 0.6, i * 0.07))
    sparkle = bandpass(noise(d), 5000, 9000) * env(int(SR * d), 0.2, 0.3, 0.2, 0.4) * 0.15
    return space(mix(*parts, sparkle), 0.35)


@sfx
def cast_engage_dash():
    d = 0.5
    n = int(SR * d)
    roar = lp2(noise(d), sweep(400, 3000, d)) * env(n, 0.05, 0.2, 0.6, 0.15)
    eng = drive(osc(sweep(60, 160, d), shape="saw"), 3) * env(n, 0.02, 0.2, 0.6, 0.15)
    return mix(roar * 1.2, lp2(eng, 1200) * 0.6)


@sfx
def cast_hook():
    d = 0.45
    n = int(SR * d)
    chain = np.zeros(n)
    for k in range(9):
        tick = bandpass(noise(0.02), 1500, 6000) * perc(int(SR * 0.02), decay=0.004)
        chain = mix(chain, at(tick * (1 - k / 12), 0.03 + k * 0.035))
    launch = osc(sweep(900, 300, 0.25), shape="square", pw=0.25) * perc(int(SR * 0.25), decay=0.1)
    return mix(lp2(launch, 3000) * 0.5, chain[:n] * 0.8)


@sfx
def cast_field():
    d = 0.9
    n = int(SR * d)
    wob = 1 + 0.6 * np.sin(phase(np.full(n, 6.0)))
    drone = lp2(osc(82, d, "saw") + osc(82.6, d, "saw"), 400 + 500 * wob) * env(n, 0.1, 0.3, 0.5, 0.3)
    bloom = fm(sweep(160, 320, d), 0.5, 2.0, None) * env(n, 0.2, 0.3, 0.3, 0.3) * 0.4
    return space(mix(drone * 0.7, bloom), 0.3)


@sfx
def cast_haste():
    d = 0.45
    n = int(SR * d)
    up = osc(sweep(400, 1600, d), shape="tri") * env(n, 0.01, 0.3, 0.3, 0.1)
    arp = mix(*[at(osc(f, 0.08, "square", 0.3) * perc(int(SR * 0.08), decay=0.03), i * 0.05)
                for i, f in enumerate([660, 880, 1100, 1320, 1760])])
    return space(mix(up * 0.6, lp2(arp, 4000) * 0.4), 0.2)


@sfx
def cast_ally_amplify():
    # A charging hum that rises into a bright two-note ping: power handed over.
    d = 0.5
    n = int(SR * d)
    hum = fm(sweep(180, 360, d), 2.0, 1.5 * env(n, 0.05, 0.3, 0.6, 0.15), None) * env(n, 0.05, 0.25, 0.5, 0.15)
    ping = mix(at(osc(990, 0.12, "sine") * perc(int(SR * 0.12), decay=0.05), 0.18),
               at(osc(1480, 0.16, "sine") * perc(int(SR * 0.16), decay=0.07), 0.26))
    return space(mix(hum * 0.5, ping * 0.6), 0.22)


@sfx
def cast_stasis():
    # A glassy freeze: a high shimmer that locks into a held chord.
    d = 0.7
    n = int(SR * d)
    shimmer = mix(*[osc(f, d, "sine") * env(n, 0.02, 0.2, 0.5, 0.3) * 0.3 for f in (1320, 1660, 1980)])
    crack = bandpass(noise(0.08), 3000, 9000) * perc(int(SR * 0.08), decay=0.02)
    return space(mix(shimmer, crack * 0.6), 0.3)


@sfx
def cast_ally_stasis():
    d = 0.7
    n = int(SR * d)
    beam = osc(sweep(600, 1400, 0.2), shape="tri") * perc(int(SR * 0.2), decay=0.08) * 0.4
    shimmer = mix(*[osc(f, d, "sine") * env(n, 0.05, 0.2, 0.45, 0.3) * 0.25 for f in (990, 1320, 1760)])
    return space(mix(beam, at(shimmer, 0.08)), 0.3)


@sfx
def cast_ally_dash():
    d = 0.42
    n = int(SR * d)
    whoosh = lp2(noise(d), sweep(800, 4000, d) * np.sin(np.linspace(0, np.pi, n)) + 300) * np.sin(np.linspace(0, np.pi, n)) ** 1.5
    clamp = osc(sweep(220, 110, 0.12), shape="square") * perc(int(SR * 0.12), decay=0.04) * 0.3
    return space(mix(whoosh * 0.6, at(lp2(clamp, 1800), 0.3)), 0.2)


@sfx
def cast_grapple():
    d = 0.4
    n = int(SR * d)
    launch = osc(sweep(300, 900, 0.1), shape="saw") * perc(int(SR * 0.1), decay=0.04) * 0.3
    cable = bandpass(noise(d), 1500, 5000) * env(n, 0.01, 0.1, 0.4, 0.15) * 0.35
    return space(mix(lp2(launch, 3000), cable), 0.15)


@sfx
def cast_reveal():
    d = 0.8
    beeps = mix(*[at(osc(1760, 0.06, "sine") * perc(int(SR * 0.06), decay=0.03), t) for t in (0.0, 0.18, 0.36)])
    sweep_tone = osc(sweep(400, 1200, d), shape="sine") * env(int(SR * d), 0.1, 0.3, 0.3, 0.3) * 0.25
    return space(mix(beeps * 0.5, sweep_tone), 0.35)


@sfx
def cast_repulse():
    d = 0.6
    n = int(SR * d)
    thump = osc(sweep(140, 38, d), shape="sine") * perc(n, decay=0.18)
    blast = lp2(noise(d), sweep(5000, 300, d)) * perc(n, decay=0.12)
    ring = fm(220, 1.41, 3.0, d) * perc(n, decay=0.2) * 0.25
    return space(mix(drive(thump, 2), blast * 0.8, ring), 0.25)


@sfx
def cast_blink():
    d = 0.35
    out = osc(sweep(2400, 200, 0.12), shape="sine") * perc(int(SR * 0.12), decay=0.05)
    inn = osc(sweep(200, 2400, 0.14), shape="sine") * env(int(SR * 0.14), 0.1, 0.02, 0.0, 0.02)
    sh = crush(mix(out, at(inn, 0.12)), 5, 3) * 0.7
    return space(mix(sh, at(bandpass(noise(0.08), 3000, 9000) * perc(int(SR * 0.08), decay=0.02) * 0.4, 0.24)), 0.3)


@sfx
def cast_global_sight_cap():
    """Nightfall: the light drains out. A falling hush with a low bell under it."""
    d = 1.2
    n = int(SR * d)
    drain = lp2(noise(d), sweep(6000, 200, d)) * env(n, 0.02, 0.3, 0.5, 0.4) * 0.5
    bell = fm(98, 2.0, 2.2, d) * perc(n, decay=0.45) * 0.4
    fall = osc(sweep(880, 110, d), shape="sine") * env(n, 0.05, 0.3, 0.3, 0.4) * 0.2
    return space(mix(drain, bell, fall), 0.45, 1.3)


@sfx
def cast_ult():
    """Layered on top of any R cast: a deep power-up swell."""
    d = 1.1
    n = int(SR * d)
    sub = osc(sweep(45, 90, d), shape="sine") * env(n, 0.3, 0.4, 0.4, 0.4)
    pad = lp2(osc(sweep(110, 220, d), shape="saw") + osc(sweep(111, 222, d), shape="saw"), sweep(300, 3000, d)) * env(n, 0.4, 0.3, 0.4, 0.4)
    return space(mix(sub, pad * 0.35), 0.4, 1.4)


# ------------------------------------------------------------ ability impacts

@sfx
def area_land():
    d = 0.8
    n = int(SR * d)
    boom = osc(sweep(120, 30, d), shape="sine") * perc(n, decay=0.25)
    crack = lp2(noise(d), sweep(8000, 400, d)) * perc(n, decay=0.1)
    return space(mix(drive(boom, 2.5), crack), 0.3)


@sfx
def stun_hit():
    d = 0.6
    n = int(SR * d)
    zap = crush(osc(sweep(1200, 900, d), shape="square", pw=0.5), 4, 4) * perc(n, decay=0.25)
    buzz = osc(60, d, "saw") * (osc(30, d, "square") > 0) * perc(n, decay=0.3) * 0.4
    return space(mix(lp2(zap, 3000) * 0.6, lp2(buzz, 900)), 0.2)


@sfx
def passive_proc():
    """A passive firing: a soft two-note chime. The mix row for every
    Voyager's own passive sounds (core/audio.gd play_passive)."""
    a = osc(1047, 0.2, "sine") * perc(int(SR * 0.2), decay=0.07)
    b = osc(1568, 0.25, "sine") * perc(int(SR * 0.25), decay=0.08)
    return space(mix(a * 0.4, at(b * 0.35, 0.05)), 0.25)


@sfx
def root_hit():
    """Root (Ballast Plating): cargo straps cinch tight, a metal clank and a
    low ratchet, so it reads as held in place rather than stunned."""
    d = 0.5
    n = int(SR * d)
    clank = fm(sweep(320, 260, 0.25), 2.76, 4 * perc(int(SR * 0.25), decay=0.03)) * perc(int(SR * 0.25), decay=0.08)
    ratchet = mix(*[at(bandpass(noise(0.02), 1500, 5000) * perc(int(SR * 0.02), decay=0.004) * (1 - k / 8), 0.06 + k * 0.03) for k in range(6)])
    thud = osc(sweep(110, 55, d), shape="sine") * perc(n, decay=0.12) * 0.7
    return space(mix(clank * 0.7, ratchet * 0.8, thud), 0.18)


@sfx
def knockup_hit():
    """Knock-up (Anchor Drop): a heavy ground thump that throws the target up,
    with a rising whoosh."""
    d = 0.55
    n = int(SR * d)
    thump = drive(osc(sweep(120, 40, d), shape="sine"), 2.5) * perc(n, decay=0.15)
    lift = lp2(noise(d), sweep(400, 4000, d)) * env(n, 0.02, 0.25, 0.2, 0.15) * 0.6
    return space(mix(thump, lift), 0.2)


@sfx
def cleanse():
    """A cleanse landing (Broadcast): a bright glassy shimmer up and away."""
    d = 0.45
    n = int(SR * d)
    parts = [at(osc(f, 0.3, "sine") * perc(int(SR * 0.3), decay=0.1) * 0.35, i * 0.04) for i, f in enumerate([1568, 2093, 2637, 3136])]
    air = bandpass(noise(d), 5000, 11000) * env(n, 0.05, 0.15, 0.1, 0.2) * 0.2
    return space(mix(*parts, air), 0.3)


@sfx
def cooldown_reset():
    """An ability back up at once (a takedown reset): a quick rising double ping."""
    a = osc(sweep(900, 1400, 0.08), shape="tri") * perc(int(SR * 0.08), decay=0.04)
    b = osc(1800, 0.18, "sine") * perc(int(SR * 0.18), decay=0.06)
    return space(mix(a * 0.6, at(b * 0.7, 0.07)), 0.22)


@sfx
def hook_hit():
    d = 0.35
    n = int(SR * d)
    clang = fm(310, 2.76, 4 * perc(n, decay=0.05), d) * perc(n, decay=0.15)
    reel = mix(*[at(bandpass(noise(0.015), 2000, 6000) * perc(int(SR * 0.015), decay=0.004), 0.06 + k * 0.025) for k in range(8)])
    return mix(clang, reel * 0.5)


@sfx
def shield_break():
    d = 0.5
    parts = [at(fm(f, 3.5, 2.0, 0.25) * perc(int(SR * 0.25), decay=0.06), i * 0.025)
             for i, f in enumerate([1800, 1400, 2300, 1100])]
    return space(mix(*parts, bandpass(noise(d), 3000, 9000) * perc(int(SR * d), decay=0.08) * 0.5), 0.25)


# ------------------------------------------------------------ combat

@sfx
def attack_melee():
    d = 0.18
    n = int(SR * d)
    swish = bandpass(noise(d), 800, sweep(2000, 6000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 2
    hum = osc(sweep(260, 140, d), shape="saw") * perc(n, decay=0.06) * 0.3
    return mix(swish, lp2(hum, 1500))


@sfx
def attack_ranged():
    d = 0.2
    n = int(SR * d)
    pew = osc(sweep(1600, 500, d), shape="square", pw=0.4) * perc(n, decay=0.05)
    return lp2(pew, 3500)


@sfx
def cannon_shot():
    """A siege crawler's shell leaving the barrel: a low thump, a crack and a short smoky tail."""
    d = 0.42
    n = int(SR * d)
    thump = drive(osc(sweep(150, 45, d), shape="sine"), 2.5) * perc(n, decay=0.09)
    crack = crush(bandpass(noise(d), 900, 4500), 6, 2) * perc(n, decay=0.025)
    whistle = fm(sweep(900, 520, 0.18), 1.0, 1.2, None) * perc(int(SR * 0.18), decay=0.06) * 0.25
    tail = lp2(noise(d), 900) * perc(n, decay=0.14) * 0.35
    return space(mix(thump, crack * 0.8, at(whistle, 0.02), tail), 0.15, 0.4)


@sfx
def hit():
    d = 0.14
    n = int(SR * d)
    body = osc(sweep(220, 90, d), shape="sine") * perc(n, decay=0.04)
    tick = bandpass(noise(d), 1500, 5000) * perc(n, decay=0.015)
    return mix(body, tick * 0.7)


@sfx
def hit_champion():
    d = 0.2
    n = int(SR * d)
    body = drive(osc(sweep(260, 70, d), shape="sine"), 2) * perc(n, decay=0.06)
    snap = crush(bandpass(noise(d), 1200, 6000), 6, 2) * perc(n, decay=0.02)
    return mix(body, snap * 0.8)


@sfx
def crit_attack():
    # A heavy hit with a bright metallic ring on top: an attack crit.
    d = 0.42
    n = int(SR * d)
    body = drive(osc(sweep(320, 60, d), shape="sine"), 3) * perc(n, decay=0.08)
    snap = crush(bandpass(noise(d), 1500, 7000), 5, 2) * perc(n, decay=0.025)
    ring = fm(1320, 2.01, 3 * perc(n, decay=0.05), d) * perc(n, decay=0.18)
    return space(mix(body, snap * 0.9, ring * 0.45), 0.18, 0.6)


@sfx
def crit_spell():
    # A crackling plasma burst that rises: a spell crit.
    d = 0.5
    n = int(SR * d)
    zap = lp2(osc(sweep(400, 1800, 0.12), shape="saw"), 5000) * perc(int(SR * 0.12), decay=0.05)
    burst = bandpass(noise(d), 2000, 9000) * perc(n, decay=0.06)
    shimmer = fm(880, 1.5, 4 * perc(n, decay=0.12), d) * perc(n, decay=0.22)
    return space(mix(zap, burst * 0.7, shimmer * 0.5), 0.25, 0.8)


@sfx
def hit_structure():
    d = 0.25
    n = int(SR * d)
    clank = fm(180, 1.73, 5 * perc(n, decay=0.03), d) * perc(n, decay=0.08)
    return mix(clank, lp2(noise(d), 1500) * perc(n, decay=0.03) * 0.5)


@sfx
def tower_shot():
    d = 0.5
    n = int(SR * d)
    charge = osc(sweep(300, 900, 0.12), shape="sine") * env(int(SR * 0.12), 0.1, 0.01, 0, 0.01)
    beam = fm(sweep(700, 180, d - 0.1), 1.0, 2.5, None) * perc(int(SR * (d - 0.1)), decay=0.15)
    return space(mix(charge * 0.4, at(drive(beam, 2), 0.1)), 0.25)


@sfx
def tower_shot_ramp():
    """A tower's second shot in a row at a Voyager: tower_shot, higher and with
    a hotter charge-up (data/tower_rules.gd ramp)."""
    d = 0.5
    n = int(SR * d)
    charge = osc(sweep(400, 1300, 0.12), shape="saw") * env(int(SR * 0.12), 0.08, 0.01, 0, 0.01)
    beam = fm(sweep(950, 230, d - 0.1), 1.0, 3.2, None) * perc(int(SR * (d - 0.1)), decay=0.16)
    return space(mix(lp2(charge, 4000) * 0.4, at(drive(beam, 2.6), 0.1)), 0.25)


@sfx
def tower_shot_max():
    """A tower shot at the ramp cap: a doubled, overdriven bolt with a
    crackling charge, the cue that it will splash."""
    d = 0.55
    n = int(SR * d)
    charge = osc(sweep(500, 1800, 0.14), shape="square", pw=0.3) * env(int(SR * 0.14), 0.08, 0.01, 0, 0.01)
    crackle = bandpass(noise(0.14), 2500, 8000) * perc(int(SR * 0.14), decay=0.06) * 0.5
    beam = fm(sweep(1200, 260, d - 0.12), 1.0, 4.0, None) * perc(int(SR * (d - 0.12)), decay=0.18)
    sub = osc(sweep(180, 60, d - 0.12), shape="sine") * perc(int(SR * (d - 0.12)), decay=0.14) * 0.6
    return space(mix(lp2(charge, 4500) * 0.4, crackle, at(drive(beam, 3.2), 0.12), at(sub, 0.12)), 0.28)


@sfx
def tower_splash():
    """A capped tower bolt bursting on its target: a short energy blast with
    a plasma hiss and a low thump."""
    d = 0.7
    n = int(SR * d)
    thump = drive(osc(sweep(140, 40, d), shape="sine"), 2.5) * perc(n, decay=0.18)
    blast = lp2(noise(d), sweep(6000, 400, d)) * perc(n, decay=0.12)
    zap = fm(sweep(1600, 300, 0.25), 1.41, 3.0, None) * perc(int(SR * 0.25), decay=0.07) * 0.5
    return space(mix(thump, blast * 0.8, zap), 0.3, 1.2)


@sfx
def tower_warning():
    """An enemy tower just picked you: a sharp rising two-tone alarm."""
    d = 0.11
    a = lp2(osc(sweep(880, 1320, d), shape="square", pw=0.35), 3200) * env(int(SR * d), 0.003, 0.03, 0.6, 0.04)
    b = lp2(osc(sweep(1100, 1650, d), shape="square", pw=0.35), 3200) * env(int(SR * d), 0.003, 0.03, 0.6, 0.04)
    return space(mix(a, at(b, 0.13)), 0.18)


@sfx
def minion_death():
    d = 0.3
    n = int(SR * d)
    pop = crush(osc(sweep(900, 120, d), shape="square", pw=0.5), 5, 3) * perc(n, decay=0.08)
    sizzle = bandpass(noise(d), 2000, 7000) * perc(n, decay=0.1) * 0.4
    return lp2(mix(pop * 0.6, sizzle), 5000)


@sfx
def champion_death():
    d = 1.4
    n = int(SR * d)
    fall = osc(sweep(440, 55, d), shape="saw") + osc(sweep(445, 56, d), shape="saw")
    fall = lp2(fall, sweep(3000, 200, d)) * env(n, 0.01, 0.6, 0.3, 0.6)
    burst = lp2(noise(0.5), sweep(6000, 300, 0.5)) * perc(int(SR * 0.5), decay=0.12)
    return space(mix(fall * 0.5, burst), 0.4, 1.3)


@sfx
def structure_destroyed():
    d = 2.2
    n = int(SR * d)
    boom = drive(osc(sweep(80, 25, d), shape="sine"), 3) * perc(n, decay=0.5)
    rumble = lp2(noise(d), sweep(2500, 120, d)) * perc(n, decay=0.6)
    debris = mix(*[at(fm(f, 2.3, 3, 0.2) * perc(int(SR * 0.2), decay=0.05) * 0.25, t)
                   for f, t in [(900, 0.25), (1300, 0.4), (700, 0.6), (1100, 0.8)]])
    return space(mix(boom, rumble * 0.9, debris), 0.35, 1.6)


@sfx
def ward_place():
    d = 0.5
    blips = mix(*[at(osc(f, 0.09) * perc(int(SR * 0.09), decay=0.04), i * 0.09) for i, f in enumerate([880, 1320])])
    ping = fm(1760, 2.0, 1.0, 0.4) * perc(int(SR * 0.4), decay=0.15) * 0.4
    return space(mix(blips, at(ping, 0.18)), 0.35)


@sfx
def ward_destroyed():
    d = 0.4
    n = int(SR * d)
    fizz = crush(osc(sweep(1320, 220, d), shape="square", pw=0.5), 4, 4) * perc(n, decay=0.12)
    return lp2(fizz, 3000)


# ------------------------------------------------------------ economy, progress

@sfx
def gold():
    a = osc(1318, 0.12, "sine") * perc(int(SR * 0.12), decay=0.05)
    b = osc(1976, 0.25, "sine") * perc(int(SR * 0.25), decay=0.09)
    return space(mix(a, at(b, 0.05)) * 0.8, 0.15)


@sfx
def last_hit_coin():
    # A bright two-strike coin: a metallic FM "clink" and a higher ring with
    # a tiny noise tick on the attack, short so rapid last hits stay clean.
    tick = highpass(noise(0.015), 5000) * perc(int(SR * 0.015), decay=0.004) * 0.35
    a = fm(2093, 3.5, 1.2, 0.14) * perc(int(SR * 0.14), decay=0.045)
    b = fm(3136, 2.76, 0.8, 0.28) * perc(int(SR * 0.28), decay=0.1)
    shimmer = osc(4186, 0.2, "sine") * perc(int(SR * 0.2), decay=0.06) * 0.25
    return space(mix(tick, a * 0.8, at(b, 0.055), at(shimmer, 0.055)), 0.12)


@sfx
def gold_big():
    notes = [988, 1318, 1568, 1976]
    parts = [at(fm(f, 2.0, 0.6, 0.3) * perc(int(SR * 0.3), decay=0.1), i * 0.05) for i, f in enumerate(notes)]
    return space(mix(*parts), 0.25)


@sfx
def level_up():
    notes = [392, 523, 659, 784, 1047]
    parts = []
    for i, f in enumerate(notes):
        tone = (osc(f, 0.6, "saw") + osc(f * 1.005, 0.6, "saw")) * 0.5
        tone = lp2(tone, 2500) * env(int(SR * 0.6), 0.01, 0.2, 0.3, 0.3)
        parts.append(at(tone, i * 0.07))
    swell = osc(sweep(196, 392, 1.0), shape="sine") * env(int(SR * 1.0), 0.2, 0.3, 0.3, 0.4) * 0.5
    return space(mix(*parts, swell), 0.35, 1.2)


@sfx
def skill_learn():
    a = osc(784, 0.1, "tri") * perc(int(SR * 0.1), decay=0.05)
    b = osc(1175, 0.25, "tri") * perc(int(SR * 0.25), decay=0.1)
    return space(mix(a, at(b, 0.06)), 0.2)


@sfx
def item_buy():
    clunk = lp2(noise(0.05), 1500) * perc(int(SR * 0.05), decay=0.01)
    ding = mix(osc(1047, 0.35) * perc(int(SR * 0.35), decay=0.12),
               osc(1568, 0.35) * perc(int(SR * 0.35), decay=0.12) * 0.6)
    return space(mix(clunk, at(ding, 0.04)), 0.2)


@sfx
def item_sell():
    ding = mix(osc(1047, 0.3) * perc(int(SR * 0.3), decay=0.1),
               at(osc(784, 0.3) * perc(int(SR * 0.3), decay=0.1), 0.07))
    return space(ding, 0.2)


@sfx
def recall_start():
    d = 1.2
    n = int(SR * d)
    hum = fm(sweep(150, 300, d), 2.0, 1.0 + np.linspace(0, 2, n), None) * env(n, 0.3, 0.3, 0.5, 0.4)
    return space(hum * 0.8, 0.35, 1.2)


@sfx
def recall_depart():
    d = 0.6
    n = int(SR * d)
    zap = fm(sweep(200, 1800, 0.35), 1.5, 2.0 * perc(int(SR * 0.35), decay=0.2)) * env(int(SR * 0.35), 0.01, 0.15, 0.3, 0.12)
    rush = lp2(noise(d), sweep(800, 9000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.6
    thump = osc(sweep(120, 50, 0.2)) * perc(int(SR * 0.2), decay=0.08) * 0.7
    return space(mix(thump, zap * 0.7, rush), 0.3)


@sfx
def teleport_lock():
    d = 0.8
    n = int(SR * d)
    ping = mix(osc(880, 0.5) * perc(int(SR * 0.5), decay=0.12),
               at(osc(1320, 0.4) * perc(int(SR * 0.4), decay=0.1) * 0.6, 0.09))
    hum = fm(sweep(220, 440, d), 2.0, 1.2, None) * env(n, 0.1, 0.3, 0.3, 0.3) * 0.35
    return space(mix(lp2(hum, 1800), ping * 0.7), 0.4, 1.1)


@sfx
def recall_done():
    d = 0.7
    n = int(SR * d)
    up = osc(sweep(300, 2400, 0.25), shape="sine") * env(int(SR * 0.25), 0.05, 0.1, 0.5, 0.1)
    bloom = lp2(noise(d), sweep(6000, 400, d)) * perc(n, decay=0.15) * 0.5
    chime = osc(1568, 0.5) * perc(int(SR * 0.5), decay=0.15) * 0.4
    return space(mix(up * 0.6, at(bloom, 0.2), at(chime, 0.22)), 0.35)


@sfx
def respawn():
    d = 0.9
    n = int(SR * d)
    sweep_up = (osc(sweep(110, 440, d), shape="saw") + osc(sweep(111, 444, d), shape="saw")) * 0.5
    sweep_up = lp2(sweep_up, sweep(300, 4000, d)) * env(n, 0.2, 0.2, 0.6, 0.3)
    return space(sweep_up, 0.35)


# ------------------------------------------------------------ objectives

@sfx
def drones_spawn():
    d = 1.4
    n = int(SR * d)
    beeps = mix(*[at(osc(f, 0.12, "square", 0.3) * perc(int(SR * 0.12), decay=0.05), t)
                  for f, t in [(660, 0.0), (660, 0.18), (990, 0.36)]])
    hover = lp2(osc(sweep(70, 110, d), shape="saw") * (1 + 0.5 * np.sin(phase(np.full(n, 9.0)))), 600) * env(n, 0.4, 0.3, 0.5, 0.5)
    return space(mix(lp2(beeps, 3000) * 0.6, hover * 0.5), 0.4, 1.3)


@sfx
def drone_death():
    d = 0.5
    n = int(SR * d)
    spin = osc(sweep(1400, 200, d), shape="saw") * perc(n, decay=0.15)
    zap = crush(bandpass(noise(d), 1500, 6000), 5, 3) * perc(n, decay=0.06)
    return lp2(mix(spin * 0.5, zap * 0.7), 5000)


@sfx
def salvage_pickup():
    notes = [523, 784, 1047, 1568]
    parts = [at(fm(f, 1.5, 0.8, 0.45) * perc(int(SR * 0.45), decay=0.15), i * 0.08) for i, f in enumerate(notes)]
    coins = mix(*[at(osc(2093, 0.08) * perc(int(SR * 0.08), decay=0.03) * 0.3, 0.35 + k * 0.06) for k in range(4)])
    return space(mix(*parts, coins), 0.35, 1.2)


@sfx
def pool_unlock():
    d = 1.5
    n = int(SR * d)
    chord = sum(lp2(osc(f, d, "saw"), 2000) * 0.25 for f in [262, 330, 392, 523])
    chord *= env(n, 0.3, 0.4, 0.5, 0.6)
    bell = fm(1047, 3.5, 1.5, 1.0) * perc(int(SR * 1.0), decay=0.3) * 0.5
    return space(mix(chord, at(bell, 0.1)), 0.4, 1.4)


@sfx
def ruin_recapture():
    d = 1.3
    n = int(SR * d)
    build = mix(*[at(fm(220 * (1 + k * 0.25), 2.0, 1.5, 0.15) * perc(int(SR * 0.15), decay=0.05), k * 0.12) for k in range(5)])
    lock = drive(osc(sweep(160, 80, 0.5), shape="sine"), 2) * perc(int(SR * 0.5), decay=0.15)
    hum = lp2(osc(110, 0.7, "saw"), 800) * env(int(SR * 0.7), 0.05, 0.3, 0.3, 0.3) * 0.4
    return space(mix(build * 0.6, at(lock, 0.6), at(hum, 0.6)), 0.35, 1.3)


@sfx
def relay_gate_spawn():
    d = 2.4
    n = int(SR * d)
    sub = osc(sweep(30, 55, d), shape="sine") * env(n, 0.8, 0.5, 0.5, 0.8)
    pad = lp2(osc(55, d, "saw") + osc(55.4, d, "saw") + osc(82.5, d, "saw"), sweep(200, 1800, d)) * env(n, 0.8, 0.5, 0.5, 0.8)
    beacon = mix(*[at(fm(880, 1.5, 1.0, 0.35) * perc(int(SR * 0.35), decay=0.12) * 0.35, t) for t in (0.9, 1.4)])
    return space(mix(sub, pad * 0.3, beacon), 0.45, 1.6)


@sfx
def relay_gate_taken():
    d = 2.0
    n = int(SR * d)
    blast = space(drive(osc(sweep(90, 30, 0.8), shape="sine"), 3) * perc(int(SR * 0.8), decay=0.3), 0.3)
    choir = sum(lp2(osc(f, d, "saw") + osc(f * 1.004, d, "saw"), 2500) * 0.15 for f in [262, 392, 523, 659])
    choir *= env(n, 0.15, 0.6, 0.4, 0.8)
    return space(mix(blast, at(choir, 0.1)), 0.4, 1.6)


@sfx
def beacon_open():
    """The Spire Beacon comes online: a rising crystalline shimmer over a
    soft low hum, then three bright bell pings climbing up the mast."""
    d = 2.2
    n = int(SR * d)
    hum = lp2(osc(73.4, d, "saw") + osc(73.8, d, "saw"), sweep(300, 1200, d)) * env(n, 0.6, 0.6, 0.4, 0.6) * 0.25
    shimmer = bandpass(noise(d), 4000, 9000) * env(n, 1.0, 0.3, 0.2, 0.9) * 0.12
    pings = mix(*[at(fm(f, 2.0, 1.2, 0.5) * perc(int(SR * 0.5), decay=0.16) * 0.32, t)
                  for f, t in ((1175, 0.7), (1568, 0.95), (2349, 1.2))])
    return space(mix(hum, shimmer, pings), 0.4, 1.4)


@sfx
def beacon_captured():
    """A team takes the Beacon: a bright beam-up sweep and a wide major chord
    that rings out, shorter and lighter than the Relay gate."""
    d = 1.8
    n = int(SR * d)
    beam = fm(sweep(400, 2400, 0.5), 1.0, 2.0 * perc(int(SR * 0.5), decay=0.2)) * perc(int(SR * 0.5), decay=0.25) * 0.4
    chord = sum(lp2(osc(f, d, "tri") + osc(f * 1.003, d, "tri"), 3200) * 0.16 for f in [440, 554, 659, 880])
    chord *= env(n, 0.05, 0.4, 0.4, 1.0)
    return space(mix(beam, at(chord, 0.25)), 0.35, 1.5)


@sfx
def objective_alert():
    """A team-wide heads-up ping (enemy took an objective, etc.)."""
    blips = mix(*[at(osc(f, 0.16, "sine") * perc(int(SR * 0.16), decay=0.07), t)
                  for f, t in [(1175, 0.0), (880, 0.14), (1175, 0.28)]])
    return space(blips, 0.3)


# ------------------------------------------------------------ team pings
# One short, distinct cue per ping type (core/pings.gd), so a teammate can
# tell what was pinged without looking.

def _blip(f, d, shape="sine", decay=0.06):
    return osc(f, d, shape) * perc(int(SR * d), decay=decay)


@sfx
def ping_alert():
    """Look here: a bright two-note chirp."""
    return space(mix(_blip(1320, 0.12), at(_blip(1760, 0.16), 0.07)), 0.25)


@sfx
def ping_danger():
    """Danger: a low, buzzy double warning."""
    d = 0.16
    a = lp2(osc(sweep(520, 380, d), shape="saw"), 2200) * env(int(SR * d), 0.004, 0.08, 0.4, 0.05)
    b = lp2(osc(sweep(520, 380, d), shape="square", pw=0.3), 1600) * env(int(SR * d), 0.004, 0.08, 0.4, 0.05) * 0.5
    hit = mix(a, b)
    return space(mix(hit, at(hit, 0.18)), 0.22)


@sfx
def ping_on_my_way():
    """On my way: a quick rising run."""
    notes = [660, 880, 1175]
    return space(mix(*[at(_blip(f, 0.12, "tri", 0.05), i * 0.06) for i, f in enumerate(notes)]), 0.25)


@sfx
def ping_missing():
    """Enemy missing: a questioning up-down wobble."""
    d = 0.34
    f = 900 + 260 * np.sin(np.linspace(0, 2.2 * np.pi, int(SR * d)))
    tone = fm(f, 2.0, 0.8 * perc(int(SR * d), decay=0.2)) * env(int(SR * d), 0.01, 0.2, 0.5, 0.1)
    return space(tone * 0.8, 0.28)


@sfx
def ping_assist():
    """Need help: an urgent repeating triple blip."""
    return space(mix(*[at(_blip(1046, 0.09, "square", 0.04) * 0.6, t) for t in (0.0, 0.1, 0.2)]), 0.2)


@sfx
def ping_objective():
    """Objective: a deep gong-like call with a shimmer."""
    d = 0.55
    n = int(SR * d)
    body = fm(330, 1.41, 2.0 * perc(n, decay=0.15), d) * perc(n, decay=0.25)
    shimmer = _blip(1980, 0.3, "sine", 0.12) * 0.35
    return space(mix(body, at(shimmer, 0.03)), 0.35, 1.2)


# ------------------------------------------------------------ announcements

@sfx
def kill_enemy():
    notes = [659, 988]
    parts = [at(lp2(osc(f, 0.35, "saw"), 3000) * env(int(SR * 0.35), 0.005, 0.15, 0.3, 0.15), i * 0.09) for i, f in enumerate(notes)]
    return space(mix(*parts), 0.3)


@sfx
def kill_ally():
    notes = [494, 370]
    parts = [at(lp2(osc(f, 0.4, "saw"), 1800) * env(int(SR * 0.4), 0.005, 0.15, 0.3, 0.2), i * 0.12) for i, f in enumerate(notes)]
    return space(mix(*parts), 0.3)


@sfx
def match_victory():
    seq = [(523, 0.0), (659, 0.15), (784, 0.3), (1047, 0.45)]
    parts = [at(lp2(osc(f, 1.4 - t, "saw") + osc(f * 1.005, 1.4 - t, "saw"), 3000) * env(int(SR * (1.4 - t)), 0.01, 0.3, 0.5, 0.7) * 0.4, t)
             for f, t in seq]
    return space(mix(*parts), 0.4, 1.5)


@sfx
def match_defeat():
    seq = [(392, 0.0), (349, 0.25), (311, 0.5), (262, 0.75)]
    parts = [at(lp2(osc(f, 1.6 - t, "saw") + osc(f * 0.995, 1.6 - t, "saw"), 1500) * env(int(SR * (1.6 - t)), 0.02, 0.4, 0.4, 0.7) * 0.4, t)
             for f, t in seq]
    return space(mix(*parts), 0.4, 1.5)


# ------------------------------------------------------------ UI

@sfx
def ui_click():
    return osc(sweep(1800, 1200, 0.05), shape="sine") * perc(int(SR * 0.05), decay=0.012)


@sfx
def ui_hover():
    return osc(2400, 0.03, "sine") * perc(int(SR * 0.03), decay=0.006)


@sfx
def ui_open():
    d = 0.18
    return lp2(osc(sweep(500, 1400, d), shape="tri"), 4000) * env(int(SR * d), 0.01, 0.1, 0.2, 0.06)


@sfx
def ui_close():
    d = 0.16
    return lp2(osc(sweep(1400, 500, d), shape="tri"), 4000) * env(int(SR * d), 0.01, 0.1, 0.2, 0.05)


@sfx
def ui_error():
    d = 0.22
    a = lp2(osc(196, 0.09, "square"), 1200) * env(int(SR * 0.09), 0.003, 0.04, 0.5, 0.03)
    return mix(a, at(a, 0.11))


# ------------------------------------------------------------ jungle creatures
# Each creature's own sounds (core/audio.gd MONSTER_SOUNDS maps a CampData
# model_id to its prefix). Others use attack_melee and minion_death.

@sfx
def jelly_attack():
    """A drift jelly's sting: a short wet electric zap with a soft bubble."""
    d = 0.22
    n = int(SR * d)
    zap = fm(sweep(1800, 700, d), 1.41, 2.5, d) * perc(n, decay=0.05) * 0.4
    fizz = bandpass(noise(d), 2500, 7000) * perc(n, decay=0.03) * 0.25
    bub = osc(sweep(260, 520, d)) * perc(n, decay=0.08) * 0.35
    return lp2(mix(zap, fizz, bub), 7000)


@sfx
def jelly_death():
    """A drift jelly pops into its spore cloud: a soft wet burst, a falling
    bubbly gurgle and a hiss of spores drifting off."""
    d = 0.9
    n = int(SR * d)
    pop = lp2(noise(d), 1800) * perc(n, decay=0.04) * 0.6
    gurgle = mix(*[at(osc(sweep(f, f * 0.45, 0.25)) * perc(int(SR * 0.25), decay=0.07) * 0.3, t)
                   for f, t in ((620, 0.03), (480, 0.12), (700, 0.2), (390, 0.3))])
    spores = bandpass(noise(d), 3500, 9000) * env(n, 0.05, 0.2, 0.3, 0.5) * 0.12
    return space(mix(pop, gurgle, spores), 0.25, 0.8)


@sfx
def jelly_spawn():
    """Drift jellies float in: a slow rising glassy bloom with soft chimes."""
    d = 1.2
    n = int(SR * d)
    bloom = mix(fm(330, 2.0, 0.6, d), fm(495, 2.0, 0.4, d) * 0.6) * env(n, 0.5, 0.3, 0.3, 0.4) * 0.25
    chimes = mix(*[at(fm(f, 3.0, 0.8, 0.4) * perc(int(SR * 0.4), decay=0.12) * 0.18, t)
                   for f, t in ((990, 0.35), (1320, 0.55), (1760, 0.75))])
    return space(mix(bloom, chimes), 0.35, 1.2)


# ------------------------------------------------------------ team calldowns
# Recon Satellite, Supply Pod, Rail Strike, Siege Walker (core/team_systems.gd).

@sfx
def calldown_recon_ping():
    """Satellite scan: a bright sonar ping with a long sweeping echo."""
    d = 1.4
    n = int(SR * d)
    ping = fm(1480, 2.0, 1.2 * perc(n, decay=0.25), d) * perc(n, decay=0.35) * 0.5
    sweep_tone = osc(sweep(2400, 700, d), shape="sine") * env(n, 0.01, 0.4, 0.2, 0.6) * 0.15
    return space(echo(mix(ping, sweep_tone), 0.16, 0.45, 0.4, 5), 0.3, 1.3)


@sfx
def calldown_pod_whistle():
    """Supply pod falling: a descending whistle over a rising rumble (2 s)."""
    d = 2.0
    n = int(SR * d)
    whistle = osc(sweep(2600, 700, d), shape="sine") * env(n, 0.2, 0.3, 0.8, 0.15) * 0.35
    air = lp2(noise(d), sweep(1200, 4000, d)) * np.linspace(0.05, 0.6, n) * 0.4
    return space(mix(whistle, air), 0.15)


@sfx
def calldown_pod_land():
    """Pod impact: heavy thud, metal clank, then a bright crate-open chime."""
    d = 1.3
    n = int(SR * d)
    thud = osc(sweep(140, 40, 0.5), shape="sine") * perc(int(SR * 0.5), decay=0.18) * 0.9
    dust = lowpass(noise(0.6), 1800) * perc(int(SR * 0.6), decay=0.2) * 0.5
    clank = fm(310, 3.7, 4.0 * perc(int(SR * 0.4), decay=0.05), 0.4) * perc(int(SR * 0.4), decay=0.1) * 0.35
    chime = mix(*[at(fm(f, 2.0, 0.7, 0.5) * perc(int(SR * 0.5), decay=0.15) * 0.22, t)
                  for f, t in ((880, 0.45), (1320, 0.55), (1760, 0.65))])
    return space(mix(thud, dust, clank, chime), 0.25)


@sfx
def calldown_rail_charge():
    """Rail strike warning (2.5 s): a rising charge whine with a beeping lock."""
    d = 2.5
    n = int(SR * d)
    whine = fm(sweep(180, 1600, d), 2.01, np.linspace(0.5, 3.0, n), d) * np.linspace(0.08, 0.4, n)
    beeps = mix(*[at(osc(1900, 0.06, shape="square") * perc(int(SR * 0.06), decay=0.03) * 0.12, t)
                  for t in np.cumsum([0.5, 0.45, 0.4, 0.33, 0.27, 0.2, 0.15])])
    return mix(whine, beeps)


@sfx
def calldown_rail_hit():
    """Rail strike lands: a sharp rail crack into a deep boom and long tail."""
    d = 2.2
    crack = highpass(noise(0.12), 2500) * perc(int(SR * 0.12), decay=0.02) * 0.9
    zap = fm(sweep(3000, 200, 0.25), 1.5, 4.0, 0.25) * perc(int(SR * 0.25), decay=0.06) * 0.5
    boom = osc(sweep(90, 28, 1.2), shape="sine") * perc(int(SR * 1.2), decay=0.4)
    rumble = lowpass(noise(d), 300) * perc(int(SR * d), decay=0.7) * 0.6
    return space(drive(mix(crack, zap, boom, rumble), 1.6), 0.3, 1.4)


@sfx
def calldown_walker_drop():
    """Siege walker drop: dropship engine roar, cable whine, heavy landing."""
    d = 2.6
    n = int(SR * d)
    roar = lp2(noise(d), 600 + 900 * np.sin(np.linspace(0, np.pi, n))) * np.sin(np.linspace(0, np.pi, n)) * 0.5
    engine = osc(sweep(70, 110, d), shape="saw") * env(n, 0.4, 0.5, 0.6, 0.6) * 0.15
    cable = osc(sweep(500, 900, 1.2), shape="sine") * env(int(SR * 1.2), 0.1, 0.4, 0.4, 0.3) * 0.1
    land = osc(sweep(120, 35, 0.6), shape="sine") * perc(int(SR * 0.6), decay=0.2)
    clank = fm(220, 3.3, 3.0, 0.3) * perc(int(SR * 0.3), decay=0.08) * 0.3
    return space(mix(roar, engine, at(cable, 0.6), at(mix(land, clank), 1.9)), 0.25, 1.2)


@sfx
def calldown_walker_step():
    """Siege walker footstep: a short hydraulic hiss and a heavy stomp."""
    d = 0.5
    hiss = bandpass(noise(0.18), 2000, 6000) * env(int(SR * 0.18), 0.01, 0.05, 0.3, 0.08) * 0.25
    stomp = osc(sweep(100, 40, 0.35), shape="sine") * perc(int(SR * 0.35), decay=0.12) * 0.8
    thunk = lowpass(noise(0.2), 900) * perc(int(SR * 0.2), decay=0.05) * 0.4
    return space(mix(hiss, at(mix(stomp, thunk), 0.12)), 0.12)


@sfx
def calldowns_unlocked():
    """Team calldowns unlocked: a rising three-note fanfare over a sub hit."""
    d = 1.4
    notes = mix(*[at(fm(f, 2.0, 0.9, 0.5) * perc(int(SR * 0.5), decay=0.2) * 0.3, t)
                  for f, t in ((523, 0.0), (659, 0.14), (784, 0.28), (1046, 0.42))])
    sub = osc(sweep(80, 50, 0.6), shape="sine") * perc(int(SR * 0.6), decay=0.25) * 0.5
    return space(mix(notes, sub), 0.3, 1.1)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx")
    os.makedirs(out, exist_ok=True)
    import build
    owned = build.owned()
    for name, fn in S.items():
        if (only and name not in only) or name in owned:  # kits/ makes that one now
            continue
        write(os.path.join(out, name + ".wav"), fn())
        print("wrote", name)


if __name__ == "__main__":
    main()
