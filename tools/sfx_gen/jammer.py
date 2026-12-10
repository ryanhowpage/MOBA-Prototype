"""Generate the Jammer objective's sounds into audio/sfx/jammer/.

Run from anywhere:  python3 tools/sfx_gen/jammer.py <repo root> [name ...]

The Jammer (visuals/jammer_model.gd, entities/jammer.gd) is a signal-jamming
station, so its voice is scrambled radio: detuned carriers, chopped static,
and a stuttering data warble. Files:
  jammer_online     both Jammers switch on at 8:30 (static burst, rising whine)
  jammer_hum        seamless loop played at the Jammer while it's active
  jammer_capture    short tick while capture progress fills (every ~1 s)
  jammer_contested  warble alarm when an owner Voyager stops a capture
  jammer_captured   power-down: whine falls, static cuts, confirm chime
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


def chopped_static(d, rate=22.0, seed=5, lo=1200, hi=7000):
    """Static switched on and off at random, like a jammed channel."""
    r = np.random.default_rng(seed)
    n = n_of(d)
    gate = np.repeat(r.random(int(d * rate) + 1) > 0.45, int(SR / rate) + 1)[:n].astype(float)
    gate = lowpass(gate, 300)
    return bandpass(noise(d), lo, hi) * gate


def warble(f, d, depth=0.08, rate=17.0):
    """A carrier with a fast stepped pitch wobble: scrambled data."""
    n = n_of(d)
    steps = np.repeat(np.random.default_rng(int(f)).uniform(-1, 1, int(d * rate) + 1), int(SR / rate) + 1)[:n]
    return osc(f * (1.0 + depth * steps), shape="square", pw=0.3)


@sfx
def jammer_online():
    d = 1.6
    burst = chopped_static(0.7, 30.0) * env(n_of(0.7), 0.005, 0.2, 0.5, 0.3) * 0.7
    whine = mix(osc(sweep(180, 1100, 1.2), shape="saw"), osc(sweep(184, 1130, 1.2), shape="saw")) * env(n_of(1.2), 0.05, 0.3, 0.7, 0.4)
    whine = lp2(whine, 2600) * 0.35
    data = lp2(warble(1400, 0.6), 3500) * env(n_of(0.6), 0.01, 0.1, 0.6, 0.2) * 0.18
    thump = osc(sweep(90, 40, 0.3)) * perc(n_of(0.3), decay=0.1) * 0.8
    return space(mix(thump, burst, at(whine, 0.1), at(data, 0.9)), 0.25, 1.2)


@sfx
def jammer_hum():
    # 2.0 s loop: two detuned carriers beating, chopped static and a soft
    # data stutter. Ends where it starts (whole cycles) so it loops cleanly.
    d = 2.0
    carrier = mix(osc(110.0, d, "saw"), osc(111.0, d, "saw"), osc(220.0, d, "sine") * 0.5)
    carrier = lp2(carrier, 900) * 0.35
    st = chopped_static(d, 12.0, seed=11, lo=2000, hi=6000) * 0.12
    stutter = lp2(warble(880, d, 0.05, 8.0), 2000) * (0.5 + 0.5 * np.sin(phase(1.0))) * 0.06
    x = mix(carrier, st, stutter)
    # Crossfade the tail into the head for a seamless loop.
    k = n_of(0.08)
    x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
    return x[:-k]


@sfx
def jammer_capture():
    d = 0.25
    blip = osc(sweep(900, 1400, 0.08), shape="tri") * env(n_of(0.08), 0.002, 0.03, 0.4, 0.03) * 0.6
    crack = chopped_static(0.12, 60.0, seed=2, lo=3000, hi=8000) * perc(n_of(0.12), decay=0.04) * 0.4
    return space(mix(blip, at(crack, 0.04)), 0.12)


@sfx
def jammer_contested():
    d = 0.9
    alarm = mix(*[at(osc(f, 0.18, "square", 0.4) * env(n_of(0.18), 0.004, 0.05, 0.6, 0.05), t)
                  for t, f in ((0.0, 740), (0.2, 554), (0.4, 740), (0.6, 554))])
    alarm = lp2(alarm, 3000) * 0.35
    fuzz = chopped_static(d, 25.0, seed=7) * env(n_of(d), 0.01, 0.2, 0.4, 0.3) * 0.25
    return space(mix(alarm, fuzz), 0.15)


@sfx
def jammer_captured():
    d = 2.4
    fall = mix(osc(sweep(1100, 60, 1.4), shape="saw"), osc(sweep(1130, 62, 1.4), shape="saw"))
    fall = lp2(fall, 2400) * env(n_of(1.4), 0.005, 0.3, 0.6, 0.6) * 0.35
    static = chopped_static(0.9, 40.0, seed=9) * env(n_of(0.9), 0.002, 0.1, 0.8, 0.05) * 0.5
    zap = drive(osc(sweep(300, 2000, 0.06), shape="square") * perc(n_of(0.06), decay=0.02), 3.0) * 0.4
    clunk = mix(osc(sweep(120, 45, 0.35)) * perc(n_of(0.35), decay=0.12),
                bandpass(noise(0.2), 200, 900) * perc(n_of(0.2), decay=0.05) * 0.6) * 0.9
    chime = mix(*[at(osc(f, 0.6, "sine") * env(n_of(0.6), 0.005, 0.15, 0.35, 0.35), t)
                  for t, f in ((0.0, 659), (0.12, 880), (0.24, 1319))]) * 0.4
    return space(mix(zap, static, at(fall, 0.05), at(clunk, 1.35), at(chime, 1.55)), 0.28, 1.3)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx", "jammer")
    os.makedirs(out, exist_ok=True)
    for name, fn in S.items():
        if only and name not in only:
            continue
        x = fn()
        if name == "jammer_hum":
            # Keep the loop exact: no trim, gentle peak.
            import wave
            x = normalize(x, 0.7)
            data = (np.clip(x, -1, 1) * 32767).astype("<i2")
            with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes(data.tobytes())
        else:
            write(os.path.join(out, name + ".wav"), x)
        print("wrote", name)


if __name__ == "__main__":
    main()
