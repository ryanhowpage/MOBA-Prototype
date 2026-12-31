"""Generate the sound effects no kit makes (kits/, build.py) into audio/sfx/<name>.wav.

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
def champion_death():
    d = 1.4
    n = int(SR * d)
    fall = osc(sweep(440, 55, d), shape="saw") + osc(sweep(445, 56, d), shape="saw")
    fall = lp2(fall, sweep(3000, 200, d)) * env(n, 0.01, 0.6, 0.3, 0.6)
    burst = lp2(noise(0.5), sweep(6000, 300, 0.5)) * perc(int(SR * 0.5), decay=0.12)
    return space(mix(fall * 0.5, burst), 0.4, 1.3)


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


# ------------------------------------------------------------ objectives

@sfx
def pool_unlock():
    d = 1.5
    n = int(SR * d)
    chord = sum(lp2(osc(f, d, "saw"), 2000) * 0.25 for f in [262, 330, 392, 523])
    chord *= env(n, 0.3, 0.4, 0.5, 0.6)
    bell = fm(1047, 3.5, 1.5, 1.0) * perc(int(SR * 1.0), decay=0.3) * 0.5
    return space(mix(chord, at(bell, 0.1)), 0.4, 1.4)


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


## Extra takes (<name>_v2.wav ...) of the ones you hear over and over.
TAKES = {"last_hit_coin": 5, "gold": 3, "ui_click": 3, "ward_place": 2, "ward_destroyed": 2}


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx")
    os.makedirs(out, exist_ok=True)
    import build
    import studio
    owned = build.owned()
    for name, fn in S.items():
        if (only and name not in only) or name in owned:  # kits/ makes that one now
            continue
        write(os.path.join(out, name + ".wav"), fn())
        for i in range(2, TAKES.get(name, 1) + 1):
            f = "%s_v%d" % (name, i)
            write(os.path.join(out, f + ".wav"), studio.vary(studio.rng_for(f), fn(), i))
        print("wrote", name)


if __name__ == "__main__":
    main()
