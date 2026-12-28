"""Generate the hold-to-charge sounds: audio/sfx/champions/<id>_<slot>_charge.wav.

Run from anywhere:  python3 tools/sfx_gen/charge.py <repo root> [name ...]

A charge sound plays from the moment the key goes down and is cut when the
ability fires (core/audio.gd play_charge / stop_charge), so it lasts the
full charge time and keeps rising the whole way: a tap hears only its start.

shear_r_charge: Molten Breach. Shear's plasma saw revving: a motor that
climbs from a low idle to a screaming whine, the blade's hot hiss growing,
and a scatter of spark crackle that thickens as the charge fills.
"""
import os
import sys
import numpy as np
from synth import *  # noqa: F401,F403


def shear_r_charge(d=1.5):
    n = int(SR * d)
    x = np.linspace(0.0, 1.0, n, endpoint=False)
    # Motor: 70 -> 420 Hz with a little throttle wobble, two detuned saws.
    f = 70.0 * (6.0 ** (x ** 0.8)) * (1.0 + 0.02 * np.sin(phase(np.full(n, 9.0))))
    motor = lp2(osc(f, shape="saw") + osc(f * 1.007, shape="saw") * 0.8, 900 + 3500 * x) * 0.35
    # Blade whine an octave and a fifth up, in Shear's FM color.
    whine = fm(f * 3.0, 1.33, 1.2 + 1.5 * x) * (0.05 + 0.2 * x ** 1.5)
    hiss = bandpass(noise(d), 4000, 10000) * (0.1 + 0.35 * x)
    sparks = np.zeros(n)
    t = 0.05
    click = bandpass(noise(0.015), 2500, 9000) * perc(int(SR * 0.015), decay=0.003)
    while t < d - 0.03:
        i = int(t * SR)
        sparks[i:i + len(click)] += click * (0.4 + 0.6 * t / d)
        t += 0.11 - 0.08 * (t / d) + rng.uniform(0.0, 0.03)
    body = mix(drive(motor, 2.0), whine, hiss, sparks * 0.5)
    fade_in = np.clip(x * d / 0.04, 0.0, 1.0)
    tail = np.clip((d - x * d) / 0.03, 0.0, 1.0)
    return body * fade_in * tail


if __name__ == "__main__":
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    for name, fn in [("shear_r_charge", shear_r_charge)]:
        if len(sys.argv) > 2 and name not in sys.argv[2:]:
            continue
        out = os.path.join(root, "audio", "sfx", "champions", name + ".wav")
        write(out, fn())
        print("wrote", out)
