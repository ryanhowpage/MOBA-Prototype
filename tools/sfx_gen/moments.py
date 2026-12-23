"""Basic attack, recall and death sounds that match the Lit Hull visuals.

Run from anywhere:  python3 tools/sfx_gen/moments.py <repo root> [what ...]
`what` picks parts: attacks, hits, channels, departs, deaths (default: all).

Reads tools/sfx_gen/looks.json (written by tools/sfx_gen/dump_looks.tscn
from the game's own data, so the sounds follow the visuals) and writes:

  audio/sfx/attacks/<id>.wav         each Voyager's basic attack, built from
                                     its look in visuals/attack_fx.gd: a
                                     melee swing (crisp blade stroke) or a
                                     ranged head (Kinetic knife / bolt / claw,
                                     Energy orb / star / disc / swarm), a
                                     small layer in its passive motif's
                                     texture, pitched by its recipe hue.
  audio/sfx/attacks/hit_<shape>.wav  where a ranged head lands (AttackFx.hit):
                                     white spark crackle for Kinetic heads,
                                     a soft fizz for Energy ones.
  audio/sfx/moments/chan_<form>.wav  the 12 recall channels
                                     (visuals/voyager_moments.gd CHANNELS).
  audio/sfx/moments/out_<form>.wav   the 8 recall departures (DEPARTS).
  audio/sfx/moments/death_<form>_fall.wav / _gone.wav
                                     the 14 two-beat deaths (DEATHS): "fall"
                                     plays as the Voyager dies, "gone" at
                                     VoyagerMoments.BODY_GONE (1.35 s) as the
                                     body vanishes. Audio schedules beat two,
                                     so each beat can be pitched per Voyager
                                     and stay in time with the visuals.

core/audio.gd plays these first and falls back to the older sounds
(champions/<id>_attack, recall_start, champion_death...) when a file is
missing. Everything is synthesized here (numpy only), nothing is sampled.
"""
import json
import os
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build  # noqa: E402
from studio import loudness  # noqa: E402
from synth import (SR, at, drive, echo, env, fm, highpass, lowpass, lp2,  # noqa: E402
                   mix, normalize, osc, perc, phase, space, sweep, write, crush)

CHANNELS = ["beam", "helix", "orbit", "rain", "stack", "vortex", "pulse", "cage", "halo",
            "shell", "fountain", "arcs"]
DEPARTS = ["pillar", "implode", "shatter", "sink", "launch", "bloom", "fold", "blink"]
DEATHS = ["shatter", "implode", "burnout", "short", "ascend", "freeze", "scatter", "spiral",
          "crater", "detonate", "glitch", "dissolve", "eclipse", "beacon"]
BODY_GONE = 1.35
SHAPES = ["knife", "bolt", "claw", "orb", "star", "disc", "swarm"]

# Passive motifs grouped by the texture they sound like.
TEXTURES = {
    "metal": ["rivets", "scrap", "debris", "panels", "chain", "cargo", "moorings", "cable", "clockwork",
              "filings", "grit", "scree", "accrete", "moonchips", "bite"],
    "fire": ["molten", "cinders", "embers", "slag", "reentry", "blast", "solar", "comet", "glare"],
    "ice": ["frost", "icebelt", "crystal", "shards", "prism", "stars", "notes", "hexes"],
    "volt": ["arcs", "static", "storm", "signal", "rails", "magnet", "carrier", "tracers", "designator",
             "entangle", "doppler", "scope", "survey"],
    "air": ["steam", "vent", "jets", "wake", "foam", "sails", "haze", "dust"],
    "void": ["dusk", "void", "gravity", "shroud", "nightblade", "chrono", "orbits", "field"],
    "swarm": ["petals", "drones", "nanites"],
}
TEXTURE_OF = {m: t for t, ms in TEXTURES.items() for m in ms}


# ------------------------------------------------------------------ helpers

def rng_for(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def noise(r, dur):
    return r.uniform(-1, 1, int(SR * dur))


def n_of(dur):
    return int(SR * dur)


def tone(freq, dur, shape="sine"):
    return osc(freq, dur, shape) if np.isscalar(freq) else osc(freq, shape=shape)


def ping(freq, dur=0.35, decay=0.08, partials=(1.0, 2.76, 5.4), amps=(1.0, 0.35, 0.15)):
    """A struck bell / crystal ping with inharmonic partials."""
    n = n_of(dur)
    out = np.zeros(n)
    for p, a in zip(partials, amps):
        out += a * osc(freq * p, dur) * perc(n, 0.001, decay / (0.6 + 0.4 * p))
    return out


def grains(r, dur, rate, f_lo, f_hi, gdur=0.012, shape="sine", amp_env=None):
    """Many tiny tone grains (sparkle, swarm, droplets)."""
    n = n_of(dur)
    out = np.zeros(n + n_of(gdur) + 1)
    count = int(dur * rate)
    gn = n_of(gdur)
    for _ in range(count):
        s = int(r.uniform(0, n))
        f = r.uniform(f_lo, f_hi)
        g = osc(f, gdur, shape) * perc(gn, 0.0005, gdur / 3)
        a = 1.0 if amp_env is None else amp_env[min(s, len(amp_env) - 1)]
        out[s:s + gn] += g * a * r.uniform(0.4, 1.0)
    return out[:n]


def clicks(r, dur, rate, cutoff=6000, amp_env=None):
    """Sparse noise ticks (crackle, sparks)."""
    n = n_of(dur)
    out = np.zeros(n + 200)
    for _ in range(int(dur * rate)):
        s = int(r.uniform(0, n))
        ln = int(r.uniform(20, 160))
        a = 1.0 if amp_env is None else amp_env[min(s, len(amp_env) - 1)]
        out[s:s + ln] += r.uniform(-1, 1, ln) * np.linspace(1, 0, ln) * a * r.uniform(0.3, 1.0)
    return lowpass(highpass(out[:n], cutoff * 0.3), min(cutoff * 1.4, 11000))


def ramp(dur, a, b, curve=1.0):
    return a + (b - a) * np.linspace(0, 1, n_of(dur)) ** curve


def fit(x, dur):
    n = n_of(dur)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


# ---------------------------------------------------------- texture layers

def texture(kind, r, base):
    """A short (~0.15 s) layer in a motif texture, around `base` Hz."""
    d = 0.16
    n = n_of(d)
    if kind == "metal":
        return ping(base * 2.1, d, 0.035, (1.0, 2.41, 3.9), (1.0, 0.5, 0.3)) * 0.8
    if kind == "fire":
        return clicks(r, d, 160, 3000, perc(n, 0.001, 0.07)) * 0.9
    if kind == "ice":
        return ping(base * 4.0, d, 0.05, (1.0, 2.76, 5.4), (1.0, 0.4, 0.2)) * 0.7
    if kind == "volt":
        z = osc(sweep(base * 3.0, base * 1.2, d), shape="square") * perc(n, 0.001, 0.05)
        return crush(z, 5, 3) * 0.5
    if kind == "air":
        return bandpass_noise(r, d, 1500, 6000) * env(n, 0.01, 0.12, 0, 0.02) * 0.8
    if kind == "void":
        return osc(sweep(base * 0.7, base * 0.45, d)) * env(n, 0.02, 0.1, 0, 0.03) * 0.9
    # swarm
    return grains(r, d, 260, base * 2.0, base * 4.0, 0.008, "tri", perc(n, 0.002, 0.08)) * 0.8


def bandpass_noise(r, dur, lo, hi):
    return lowpass(highpass(noise(r, dur), lo), hi)


# ---------------------------------------------------------------- attacks

def swing(r, look, base):
    """A melee swing (AttackFx.swing): a quick blade whoosh across ~0.2 s,
    tilted and crisp for Kinetic, then the landing spark on the target."""
    d = 0.32
    n = n_of(d)
    # Whoosh: band of noise sweeping up then down, peaking mid-swing.
    cut = np.concatenate([ramp(0.09, 900, 5200, 0.6), ramp(d - 0.09, 5200, 1400, 0.7)])
    w = lowpass(highpass(noise(r, d), 500), cut) * env(n, 0.03, 0.11, 0.0, 0.05, 0.02)
    # A thin metallic edge ringing along the stroke.
    edge = osc(sweep(base * 3.2, base * 2.2, 0.12), shape="saw")
    edge = highpass(edge, 1800) * perc(len(edge), 0.004, 0.04) * 0.35
    shape = look["shape"]
    # Landing: a crack whose body follows the head shape language.
    if shape == "claw":
        land = mix(*[at(clicks(r, 0.06, 900, 5000, perc(n_of(0.06), 0.001, 0.02)), k * 0.028) for k in range(3)])
    elif shape == "bolt":
        land = mix(osc(sweep(base * 1.3, base * 0.5, 0.1)) * perc(n_of(0.1), 0.001, 0.045) * 1.1,
                   clicks(r, 0.08, 500, 5000, perc(n_of(0.08), 0.001, 0.03)))
    else:  # knife
        land = mix(ping(base * 4.6, 0.15, 0.03, (1.0, 2.2), (1.0, 0.4)) * 0.6,
                   clicks(r, 0.06, 700, 7000, perc(n_of(0.06), 0.001, 0.02)))
    sparks = clicks(r, 0.14, 140, 8000, perc(n_of(0.14), 0.001, 0.05)) * 0.5
    return mix(w, at(edge, 0.05), at(land, 0.11), at(sparks, 0.12),
               at(texture(look["tex"], r, base) * 0.45, 0.12))


def launch(r, look, base):
    """A ranged head leaving (AttackFx.build_bolt), by head shape."""
    s = look["shape"]
    if s == "knife":
        d = 0.22
        body = osc(sweep(base * 5.0, base * 2.4, d), shape="tri") * perc(n_of(d), 0.001, 0.05)
        hiss = bandpass_noise(r, d, 4000, 11000) * perc(n_of(d), 0.002, 0.04) * 0.6
        out = mix(body, hiss)
    elif s == "bolt":
        d = 0.24
        body = osc(sweep(base * 2.6, base * 0.9, d), shape="square") * perc(n_of(d), 0.001, 0.06)
        thump = osc(sweep(150, 60, 0.1)) * perc(n_of(0.1), 0.001, 0.04) * 0.9
        out = mix(lp2(body, 5000) * 0.8, thump, clicks(r, 0.04, 800, 6000, perc(n_of(0.04), 0.001, 0.01)) * 0.5)
    elif s == "claw":
        d = 0.24
        out = mix(*[at(mix(osc(sweep(base * (3.4 - k * 0.3), base * 1.6, 0.08), shape="saw") * perc(n_of(0.08), 0.001, 0.025) * 0.6,
                           clicks(r, 0.05, 900, 6000, perc(n_of(0.05), 0.001, 0.015))), k * 0.035) for k in range(3)])
        out = highpass(out, 600)
    elif s == "orb":
        d = 0.32
        f = sweep(base * 0.9, base * 1.7, d) * (1 + 0.04 * np.sin(2 * np.pi * 22 * np.arange(n_of(d)) / SR))
        out = lowpass(fm(f, 2.0, ramp(d, 2.5, 0.3)), 3500) * env(n_of(d), 0.012, 0.25, 0, 0.05)
    elif s == "star":
        d = 0.36
        out = mix(ping(base * 3.0, d, 0.12), at(ping(base * 4.5, d - 0.04, 0.1) * 0.6, 0.04),
                  grains(r, 0.2, 120, base * 6, base * 10, 0.01, "sine", perc(n_of(0.2), 0.001, 0.08)) * 0.4)
    elif s == "disc":
        d = 0.34
        t = np.arange(n_of(d)) / SR
        whirr = fm(sweep(base * 1.4, base * 1.1, d), 1.5, 1.8) * (0.6 + 0.4 * np.sin(2 * np.pi * ramp(d, 30, 16) * t))
        out = lowpass(whirr, 4000) * env(n_of(d), 0.008, 0.2, 0, 0.08)
    else:  # swarm
        d = 0.34
        out = grains(r, d, 500, base * 1.6, base * 3.2, 0.014, "tri", env(n_of(d), 0.02, 0.22, 0, 0.06))
        out = mix(out, lowpass(osc(sweep(base * 0.8, base * 1.1, d), shape="saw"), 1500) * env(n_of(d), 0.02, 0.2, 0, 0.05) * 0.25)
    if look["nrg"]:
        # Energy heads sound round: soften the top, add a soft bloom.
        out = lowpass(out, 6500)
        out = space(out, 0.18, 0.6)
    return mix(out, at(texture(look["tex"], r, base) * 0.4, 0.02))


def attack(look, vid):
    r = rng_for("attack:" + vid)
    # Hue picks the register (warm reds low, blues/violets higher), plus a
    # small per-Voyager offset so same-hue Voyagers still differ.
    base = 300.0 * (2.0 ** (look["hue"] * 1.2)) * (1.0 + (zlib.crc32(vid.encode()) % 9 - 4) * 0.025)
    if look["ranged"]:
        return launch(r, look, base)
    return swing(r, look, base)


def hit(shape):
    """Where a ranged head lands (AttackFx.hit)."""
    r = rng_for("hit:" + shape)
    nrg = shape in ("orb", "star", "disc", "swarm")
    d = 0.2
    n = n_of(d)
    if nrg:
        fizz = grains(r, d, 300, 1800, 4200, 0.01, "sine", perc(n, 0.001, 0.06))
        pop = osc(sweep(700, 260, 0.08)) * perc(n_of(0.08), 0.001, 0.03)
        return space(lowpass(mix(fizz * 0.7, pop), 7000), 0.15, 0.5)
    crack = clicks(r, d, 420, 7000, perc(n, 0.001, 0.045))
    tick = {"knife": ping(3400, 0.12, 0.025, (1.0, 2.2), (1.0, 0.3)),
            "bolt": osc(sweep(260, 90, 0.08)) * perc(n_of(0.08), 0.001, 0.03),
            "claw": mix(*[at(clicks(r, 0.03, 1500, 7000), k * 0.022) for k in range(3)])}[shape]
    return mix(crack, tick * 0.8)


# ---------------------------------------------------------------- channels

CHAN_LEN = 3.2


def channel(form):
    """A recall channel: swells over CHAN_LEN while the visual builds, then
    rings out (Audio stops it on a cancel or a departure)."""
    r = rng_for("chan:" + form)
    d = CHAN_LEN
    n = n_of(d)
    t = np.arange(n) / SR
    swell = env(n, 0.5, 0.0, 1.0, 0.9) * np.linspace(0.6, 1.0, n)
    if form == "beam":
        f = ramp(d, 110, 165)
        body = mix(osc(f, shape="saw"), osc(f * 1.502, shape="saw") * 0.6, osc(f * 2.0) * 0.4)
        body = lowpass(body, ramp(d, 500, 3200))
        shim = grains(r, d, 60, 1800, 3200, 0.05, "sine", np.linspace(0.2, 1, n)) * 0.3
        out = mix(body * 0.6, shim)
    elif form == "helix":
        out = np.zeros(n)
        notes = [1, 1.25, 1.5, 2.0]
        step = 0.16
        k = 0
        while k * step < d - 0.3:
            f = 330 * notes[k % 4] * (1 + 0.15 * k * step / d)
            g = ping(f, 0.3, 0.1, (1.0, 2.0), (1.0, 0.2)) * (0.6 if k % 2 else 0.9)
            s = n_of(k * step)
            out[s:s + len(g)] += g[: n - s]
            k += 1
        out = mix(out, lowpass(osc(ramp(d, 165, 220), shape="tri"), 1200) * 0.25)
    elif form == "orbit":
        lfo = 0.5 + 0.5 * np.sin(phase(ramp(d, 2.5, 6.0)))
        out = mix(osc(ramp(d, 220, 262), shape="tri") * (0.3 + 0.7 * lfo),
                  osc(ramp(d, 440, 524)) * (1 - lfo) * 0.5)
        out = lowpass(out, 2500)
    elif form == "rain":
        out = grains(r, d, 26, 900, 2600, 0.09, "sine", np.linspace(0.4, 1.0, n))
        out = mix(out, bandpass_noise(r, d, 2500, 7000) * 0.08)
        out = echo(out, 0.09, 0.3, 0.25, 2)[:n]
    elif form == "stack":
        out = np.zeros(n)
        steps = 5
        for k in range(steps):
            s = k * (d - 0.5) / steps
            f = 196 * (2 ** (k * 3 / 12))
            ln = d - s
            g = (osc(f, ln, "tri") + 0.3 * osc(f * 2, ln)) * env(n_of(ln), 0.01, 0.25, 0.35, 0.3)
            g = mix(g, ping(f * 4, 0.2, 0.04) * 0.4)
            out[n_of(s):] += g[: n - n_of(s)] * 0.5
    elif form == "vortex":
        cut = 400 + 2600 * (0.5 + 0.5 * np.sin(phase(ramp(d, 1.5, 5.0)))) * np.linspace(0.5, 1, n)
        out = mix(lowpass(highpass(noise(r, d), 200), cut), osc(ramp(d, 70, 120)) * 0.4)
    elif form == "pulse":
        out = np.zeros(n)
        every = 0.55
        k = 0
        while k * every < d - 0.2:
            f = 880 * (1 + 0.04 * k)
            g = osc(f, 0.5) * perc(n_of(0.5), 0.002, 0.12)
            g = echo(g, 0.12, 0.35, 0.3, 3)
            s = n_of(k * every)
            out[s:s + len(g)] += g[: n - s]
            k += 1
        out = mix(out, osc(55, d) * 0.25)
    elif form == "cage":
        bars = np.zeros(n)
        for k in range(6):
            s = n_of(0.15 + k * 0.38)
            g = ping(520 * (1.0 + 0.06 * k), 0.6, 0.12, (1.0, 2.41, 3.9), (1.0, 0.5, 0.3))
            bars[s:s + len(g)] += g[: n - s] * 0.6
        hum = crush(osc(ramp(d, 100, 140), shape="square"), 6, 2) * 0.12
        out = mix(bars, lowpass(hum, 1800), clicks(r, d, 30, 6000, np.linspace(0.2, 1, n)) * 0.2)
    elif form == "halo":
        chord = [261.6, 329.6, 392.0, 523.3]
        out = mix(*[osc(f * (1 + 0.003 * np.sin(2 * np.pi * (4 + i) * t)), shape="saw") for i, f in enumerate(chord)])
        out = lowpass(out, ramp(d, 600, 2400)) * 0.35
        out = mix(out, grains(r, d, 30, 2000, 4000, 0.06, "sine", np.linspace(0, 1, n)) * 0.25)
    elif form == "shell":
        f = ramp(d, 82, 98)
        out = lowpass(mix(osc(f, shape="saw"), osc(f * 1.01, shape="saw")), ramp(d, 200, 1400)) * 0.7
        out = mix(out, osc(f * 0.5) * 0.4)
    elif form == "fountain":
        bubbles = grains(r, d, 70, 300, 900, 0.04, "sine", np.linspace(0.4, 1, n))
        gush = lowpass(highpass(noise(r, d), 400), ramp(d, 1200, 4000)) * 0.35
        out = mix(bubbles, gush, osc(ramp(d, 200, 400), shape="tri") * 0.15)
    else:  # arcs
        out = clicks(r, d, 90, 3000, np.linspace(0.3, 1.0, n))
        buzz = crush(osc(ramp(d, 120, 180), shape="saw"), 5, 3) * (r.uniform(0, 1, n) > 0.7) * 0.25
        out = mix(out, lowpass(buzz, 4000), osc(60, d) * 0.15)
    return space(out * swell, 0.2, 0.8)


# -------------------------------------------------------------- departures

def depart(form):
    r = rng_for("out:" + form)
    if form == "pillar":
        d = 0.9
        whoosh = lowpass(highpass(noise(r, d), 300), ramp(d, 800, 7000, 0.5)) * env(n_of(d), 0.02, 0.7, 0, 0.1)
        boom = osc(sweep(120, 45, 0.5)) * perc(n_of(0.5), 0.002, 0.18)
        out = mix(whoosh * 0.6, boom, osc(sweep(400, 1600, d)) * env(n_of(d), 0.05, 0.75, 0, 0.1) * 0.25)
    elif form == "implode":
        d = 0.35
        suck = lowpass(noise(r, d), ramp(d, 6000, 300)) * np.linspace(0.1, 1, n_of(d)) ** 2
        pop = mix(osc(sweep(900, 200, 0.12)) * perc(n_of(0.12), 0.001, 0.04), clicks(r, 0.08, 600, 5000) * 0.5)
        out = mix(suck * 0.7, at(pop, 0.33))
    elif form == "shatter":
        d = 0.8
        out = mix(clicks(r, 0.1, 900, 6000, perc(n_of(0.1), 0.001, 0.04)),
                  grains(r, d, 60, 2500, 6000, 0.08, "sine", perc(n_of(d), 0.001, 0.25)),
                  *[at(ping(r.uniform(1800, 4200), 0.4, 0.08) * 0.4, r.uniform(0.02, 0.35)) for _ in range(6)])
    elif form == "sink":
        d = 0.7
        out = mix(osc(sweep(500, 70, d), shape="tri") * env(n_of(d), 0.01, 0.6, 0, 0.08) * 0.6,
                  lowpass(noise(r, d), ramp(d, 3000, 200)) * env(n_of(d), 0.01, 0.5, 0, 0.1) * 0.4,
                  at(osc(sweep(90, 40, 0.3)) * perc(n_of(0.3), 0.002, 0.1), 0.35))
    elif form == "launch":
        d = 0.75
        out = mix(lowpass(highpass(noise(r, d), 500), ramp(d, 1500, 9000, 0.5)) * env(n_of(d), 0.01, 0.6, 0, 0.12) * 0.6,
                  osc(sweep(300, 2400, 0.5), shape="saw") * env(n_of(0.5), 0.005, 0.45, 0, 0.04) * 0.2,
                  osc(sweep(140, 60, 0.2)) * perc(n_of(0.2), 0.001, 0.06))
    elif form == "bloom":
        d = 1.0
        out = mix(*[at(osc(f, d - k * 0.06) * env(n_of(d - k * 0.06), 0.08, 0.6, 0.0, 0.25), k * 0.06)
                    for k, f in enumerate([392, 494, 587, 740, 880])])
        out = mix(lowpass(out, 4000) * 0.4, lowpass(highpass(noise(r, d), 2000), 7000) * env(n_of(d), 0.1, 0.6, 0, 0.2) * 0.15)
    elif form == "fold":
        d = 0.9
        clap = lambda f: mix(clicks(r, 0.05, 900, 4000, perc(n_of(0.05), 0.001, 0.015)), osc(sweep(f, f * 0.5, 0.1)) * perc(n_of(0.1), 0.001, 0.03))
        seal = osc(660, 0.7) * env(n_of(0.7), 0.06, 0.5, 0, 0.1) * 0.4
        out = mix(clap(300), at(clap(220) * 1.2, 0.28), at(seal, 0.3))
    else:  # blink
        d = 0.5
        out = mix(osc(sweep(400, 3000, 0.12), shape="saw") * env(n_of(0.12), 0.005, 0.1, 0, 0.01) * 0.4,
                  at(ping(2600, 0.45, 0.12, (1.0, 2.0, 3.0), (1.0, 0.3, 0.15)), 0.1))
        out = lowpass(out, 9000)
    return space(out, 0.2, 0.7)


# ------------------------------------------------------------------ deaths

def death(form):
    """(fall, gone): beat one as the Voyager falls (up to BODY_GONE long),
    beat two as its body vanishes."""
    r = rng_for("death:" + form)
    G = BODY_GONE
    nG = n_of(G)
    if form == "shatter":
        fall = mix(clicks(r, 0.12, 500, 6000, perc(n_of(0.12), 0.001, 0.04)), ping(3200, 0.3, 0.06) * 0.4)
        gone = mix(clicks(r, 0.15, 1200, 5000, perc(n_of(0.15), 0.001, 0.05)),
                   *[at(ping(r.uniform(1500, 4500), 0.5, 0.1) * 0.35, r.uniform(0.0, 0.3)) for _ in range(8)],
                   osc(sweep(200, 70, 0.2)) * perc(n_of(0.2), 0.001, 0.06) * 0.6)
    elif form == "implode":
        fall = lowpass(noise(r, 0.7), ramp(0.7, 4000, 600)) * env(n_of(0.7), 0.02, 0.6, 0, 0.08) * 0.5
        gone = mix(lowpass(noise(r, 0.4), ramp(0.4, 5000, 200)) * np.linspace(0.1, 1, n_of(0.4)) ** 2,
                   at(mix(osc(sweep(800, 150, 0.15)) * perc(n_of(0.15), 0.001, 0.05), clicks(r, 0.06, 800, 5000)), 0.4))
    elif form == "burnout":
        fall = mix(clicks(r, 1.0, 60, 2500, np.linspace(1, 0.3, n_of(1.0))) * 0.6,
                   lowpass(noise(r, 1.0), 1200) * env(n_of(1.0), 0.05, 0.8, 0, 0.15) * 0.2)
        gone = mix(osc(sweep(160, 50, 0.4)) * perc(n_of(0.4), 0.005, 0.12),
                   lowpass(highpass(noise(r, 1.2), 800), 5000) * env(n_of(1.2), 0.02, 1.0, 0, 0.15) * 0.4)
    elif form == "short":
        a = np.linspace(1, 0.5, nG)
        fall = mix(clicks(r, G, 140, 3000, a), crush(osc(110, G, "saw"), 5, 3) * (r.uniform(0, 1, nG) > 0.75) * a * 0.3)
        gone = mix(crush(osc(sweep(900, 60, 0.3), shape="square"), 4, 4) * perc(n_of(0.3), 0.001, 0.1) * 0.6,
                   clicks(r, 0.3, 900, 4000, perc(n_of(0.3), 0.001, 0.08)),
                   lowpass(highpass(noise(r, 0.9), 1000), 5000) * env(n_of(0.9), 0.05, 0.7, 0, 0.1) * 0.25)
    elif form == "ascend":
        fall = mix(*[at(ping(f, 0.6, 0.15, (1.0, 2.0), (1.0, 0.2)) * 0.5, k * 0.2) for k, f in enumerate([523, 659, 784])])
        d = 1.3
        gone = mix(osc(sweep(330, 1320, d)) * env(n_of(d), 0.1, 1.0, 0, 0.2) * 0.5,
                   grains(r, d, 40, 2000, 4000, 0.06, "sine", np.linspace(1, 0, n_of(d))) * 0.3)
    elif form == "freeze":
        fall = mix(clicks(r, 0.9, 80, 6000, np.linspace(0.3, 1, n_of(0.9))) * 0.5,
                   osc(sweep(2000, 2600, 0.9)) * env(n_of(0.9), 0.2, 0.6, 0, 0.1) * 0.1)
        gone = mix(clicks(r, 0.12, 1500, 6000, perc(n_of(0.12), 0.001, 0.04)),
                   *[at(ping(r.uniform(2500, 5500), 0.8, 0.2) * 0.3, r.uniform(0.02, 0.5)) for _ in range(10)])
    elif form == "scatter":
        fall = mix(*[at(ping(r.uniform(900, 1800), 0.2, 0.03, (1.0, 2.41), (1.0, 0.4)) * 0.4, r.uniform(0, 0.4)) for _ in range(4)])
        whoosh = lambda: lowpass(highpass(noise(r, 0.5), 600), ramp(0.5, 5000, 1200)) * env(n_of(0.5), 0.005, 0.45, 0, 0.04)
        gone = mix(whoosh() * 0.6, at(whoosh() * 0.5, 0.05), clicks(r, 0.4, 200, 5000, perc(n_of(0.4), 0.001, 0.12)) * 0.5)
    elif form == "spiral":
        lfo = 0.5 + 0.5 * np.sin(phase(ramp(1.0, 3, 8)))
        fall = lowpass(highpass(noise(r, 1.0), 300), 800 + 2500 * lfo) * env(n_of(1.0), 0.2, 0.7, 0, 0.1) * 0.4
        lfo2 = 0.5 + 0.5 * np.sin(phase(ramp(0.9, 8, 16)))
        whirl = lowpass(highpass(noise(r, 0.9), 400), 1500 + 4000 * lfo2) * env(n_of(0.9), 0.01, 0.8, 0, 0.1) * 0.5
        crown = mix(*[ping(f, 0.6, 0.15) * 0.3 for f in (1047, 1319, 1568)])
        gone = mix(whirl, osc(sweep(300, 900, 0.9)) * env(n_of(0.9), 0.02, 0.8, 0, 0.1) * 0.2, at(crown, 0.75))
    elif form == "crater":
        fall = mix(osc(sweep(110, 38, 0.6)) * perc(n_of(0.6), 0.002, 0.2),
                   clicks(r, 0.5, 160, 2500, perc(n_of(0.5), 0.001, 0.15)) * 0.6)
        gone = mix(lowpass(noise(r, 1.4), 300) * env(n_of(1.4), 0.05, 1.2, 0, 0.15),
                   clicks(r, 0.6, 50, 2000, np.linspace(1, 0, n_of(0.6))) * 0.3)
    elif form == "detonate":
        fall = np.zeros(nG)
        t0 = 0.0
        gap = 0.3
        while t0 < G - 0.08:
            g = osc(1800, 0.05, "square") * perc(n_of(0.05), 0.001, 0.015) * 0.3
            s = n_of(t0)
            fall[s:s + len(g)] += g[: nG - s]
            t0 += gap
            gap = max(0.07, gap * 0.78)
        boom = mix(osc(sweep(140, 30, 0.9)) * perc(n_of(0.9), 0.002, 0.3),
                   lowpass(noise(r, 1.0), ramp(1.0, 6000, 300)) * perc(n_of(1.0), 0.002, 0.25))
        gone = mix(drive(boom, 2.2), clicks(r, 0.5, 300, 4000, perc(n_of(0.5), 0.001, 0.15)) * 0.4)
    elif form == "glitch":
        fall = np.zeros(n_of(0.6))
        for k in range(5):
            s = n_of(r.uniform(0, 0.5))
            g = crush(osc(r.uniform(300, 1500), 0.05, "square"), 3, 6) * 0.4
            fall[s:s + len(g)] += g[: len(fall) - s]
        gone = mix(crush(mix(osc(sweep(2000, 200, 0.35), shape="square"), noise(r, 0.35) * 0.5), 3, 8) * env(n_of(0.35), 0.001, 0.3, 0, 0.04) * 0.6,
                   *[at(crush(osc(r.uniform(400, 2500), 0.04, "square"), 3, 4) * 0.3, r.uniform(0, 0.3)) for _ in range(6)])
    elif form == "dissolve":
        d = G
        fall = lowpass(highpass(noise(r, d), 500), 1500 + 2500 * np.linspace(0, 1, n_of(d))) * env(n_of(d), 0.3, 0.0, 1.0, 0.3) * 0.5
        gone = lowpass(highpass(noise(r, 0.8), 800), ramp(0.8, 7000, 2000)) * env(n_of(0.8), 0.005, 0.7, 0, 0.1) * 0.7
    elif form == "eclipse":
        # The visual's dark disc forms 0.35 s before the body goes: the
        # drain swells into it at the end of beat one.
        d = G
        fall = lowpass(osc(sweep(600, 90, d), shape="saw"), ramp(d, 3000, 300)) * np.linspace(0.2, 1, n_of(d)) ** 1.5 * 0.5
        gone = mix(osc(sweep(90, 40, 0.6)) * perc(n_of(0.6), 0.002, 0.2), ping(1760, 0.8, 0.2) * 0.4,
                   lowpass(highpass(noise(r, 0.4), 2000), 6000) * perc(n_of(0.4), 0.001, 0.1) * 0.3)
    else:  # beacon
        fall = mix(*[at(ping(988, 0.25, 0.05, (1.0, 2.0), (1.0, 0.2)) * 0.35, k * 0.4) for k in range(2)])
        d = 0.9
        gone = mix(osc(sweep(220, 880, 0.3), shape="saw") * env(n_of(0.3), 0.005, 0.28, 0, 0.02) * 0.3,
                   osc(880, d) * env(n_of(d), 0.01, 0.8, 0, 0.1) * 0.3, lowpass(highpass(noise(r, 0.6), 1500), 8000) * perc(n_of(0.6), 0.005, 0.2) * 0.3)
    fall = fit(fall, min(len(fall) / SR, G))
    # Shared by every death (like the team ring at the feet): a low body
    # thud and a falling tone as the Voyager drops, so a death always lands.
    thud = mix(osc(sweep(150, 48, 0.45)) * perc(n_of(0.45), 0.002, 0.16),
               lowpass(noise(r, 0.25), 900) * perc(n_of(0.25), 0.001, 0.06) * 0.5,
               osc(sweep(520, 260, 0.5), shape="tri") * env(n_of(0.5), 0.005, 0.45, 0, 0.04) * 0.18)
    fall = mix(thud * 0.9, fall * 0.8)
    return space(fall, 0.2, 0.7), space(gone, 0.22, 0.9)


# ------------------------------------------------------------------- main

def emit(path, x, peak=0.89):
    """Writes `x`, with a gentle top cut so sparks and hiss never get shrill.
    Sounds remade for the new look belong to their kit (build.py) and are left."""
    if "/".join(os.path.normpath(path)[:-4].split(os.sep)[-2:]) in build.owned():
        return
    write(path, lowpass(x, 10000), peak)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    parts = sys.argv[2:] or ["attacks", "hits", "channels", "departs", "deaths"]
    looks = json.load(open(os.path.join(root, "tools", "sfx_gen", "looks.json")))
    adir = os.path.join(root, "audio", "sfx", "attacks")
    mdir = os.path.join(root, "audio", "sfx", "moments")
    os.makedirs(adir, exist_ok=True)
    os.makedirs(mdir, exist_ok=True)
    if "attacks" in parts:
        for vid, look in sorted(looks.items()):
            look = dict(look, tex=TEXTURE_OF.get(look["motif"], "metal"))
            emit(os.path.join(adir, vid + ".wav"), attack(look, vid))
        print("attacks: %d" % len(looks))
    if "hits" in parts:
        for s in SHAPES:
            emit(os.path.join(adir, "hit_%s.wav" % s), hit(s))
    if "channels" in parts:
        for f in CHANNELS:
            emit(os.path.join(mdir, "chan_%s.wav" % f), channel(f))
    if "departs" in parts:
        for f in DEPARTS:
            emit(os.path.join(mdir, "out_%s.wav" % f), depart(f))
    if "deaths" in parts:
        for f in DEATHS:
            a, b = death(f)
            emit(os.path.join(mdir, "death_%s_fall.wav" % f), a)
            # No death's last beat rings out louder than an ultimate.
            over = max(0.0, loudness(normalize(lowpass(b, 10000), 0.89)) + 10.0)
            emit(os.path.join(mdir, "death_%s_gone.wav" % f), b, 0.89 * 10 ** (-over / 20))
    print("done")


if __name__ == "__main__":
    main()
