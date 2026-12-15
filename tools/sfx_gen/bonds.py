"""Generate the 8 lore-bond template stings: audio/sfx/bonds/<template>.wav.

Run from anywhere:  python3 tools/sfx_gen/bonds.py <repo root> [name ...]

One sting per bond template (core/synergies.gd), played for every player when
a bond fires, so each template is recognisable by ear across the map:
  setup    metal clack + rising spark (a set-up being cashed in)
  callout  two-note radio chirp with squelch (comms call)
  rescue   urgent alarm beep pair + soft whoosh toward the partner
  relay    resonant two-tone hum that swells (a zone powering up)
  crew     two quick hits, one per partner, a fifth apart
  echo     deep boom with a ringing shockwave tail (ult echo)
  rival    low brass stab + sharp crack (rivalry)
  squad    bright three-note major chord (the faction together)
"""
import os
import sys
import numpy as np
from synth import *  # noqa: F401,F403

S = {}


def sfx(fn):
    S[fn.__name__] = fn
    return fn


@sfx
def setup():
    d = 0.42
    clack = bandpass(noise(0.06), 1800, 6000) * perc(int(SR * 0.06), decay=0.015)
    ping = fm(sweep(700, 2100, 0.3), 2.0, 2.5 * perc(int(SR * 0.3), decay=0.1)) * perc(int(SR * 0.3), decay=0.14)
    return space(mix(clack, at(ping * 0.6, 0.03)), 0.2)


@sfx
def callout():
    def chirp(f):
        n = int(SR * 0.09)
        return osc(np.full(n, f), shape="square", pw=0.4) * env(n, 0.004, 0.03, 0.6, 0.03) * 0.35
    squelch = bandpass(noise(0.08), 900, 3500) * perc(int(SR * 0.08), decay=0.03) * 0.5
    return space(mix(squelch, at(chirp(1320), 0.04), at(chirp(1760), 0.15)), 0.15)


@sfx
def rescue():
    def beep(f):
        n = int(SR * 0.1)
        return osc(np.full(n, f), shape="saw") * env(n, 0.003, 0.02, 0.7, 0.03) * 0.3
    d = 0.4
    n = int(SR * d)
    whoosh = lp2(noise(d), sweep(400, 3000, d)) * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.5
    return space(mix(beep(980), at(beep(980), 0.14), at(whoosh, 0.18)), 0.2)


@sfx
def relay():
    d = 0.7
    n = int(SR * d)
    sw = env(n, 0.25, 0.2, 0.6, 0.25)
    hum = (osc(np.full(n, 220.0)) + 0.6 * osc(np.full(n, 330.0)) + 0.25 * osc(np.full(n, 660.0), shape="tri")) * sw * 0.3
    shimmer = bandpass(noise(d), 3000, 8000) * sw * 0.06
    return space(mix(hum, shimmer), 0.3)


@sfx
def crew():
    def hit(f):
        n = int(SR * 0.12)
        body = fm(np.full(n, f), 1.4, 2.0 * perc(n, decay=0.04)) * perc(n, decay=0.06)
        return mix(body, bandpass(noise(0.12), 2000, 7000) * perc(n, decay=0.02) * 0.4)
    return space(mix(hit(523.0), at(hit(784.0), 0.09)), 0.18)


@sfx
def echo():
    d = 0.9
    n = int(SR * d)
    boom = osc(sweep(140, 40, d)) * perc(n, decay=0.35) * 0.9
    ring = fm(np.full(n, 880.0), 1.5, 1.2 * perc(n, decay=0.3)) * perc(n, a=0.05, decay=0.4) * 0.25
    return space(mix(boom, ring), 0.35, 1.4)


@sfx
def rival():
    d = 0.5
    n = int(SR * d)
    brass = lp2(osc(np.full(n, 146.8), shape="saw") + osc(np.full(n, 155.6), shape="saw"), 1400) * env(n, 0.01, 0.15, 0.4, 0.2) * 0.25
    crack = highpass(noise(0.05), 2500) * perc(int(SR * 0.05), decay=0.01) * 0.8
    return space(mix(crack, at(brass, 0.01)), 0.25)


@sfx
def squad():
    parts = []
    for i, f in enumerate((523.3, 659.3, 784.0)):
        n = int(SR * 0.5)
        parts.append(at(osc(np.full(n, f), shape="tri") * env(n, 0.01, 0.2, 0.3, 0.2) * 0.28, i * 0.06))
    return space(mix(*parts), 0.3)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx", "bonds")
    os.makedirs(out, exist_ok=True)
    for name, fn in S.items():
        if only and name not in only:
            continue
        write(os.path.join(out, name + ".wav"), fn())
        print("wrote", name)


if __name__ == "__main__":
    main()
