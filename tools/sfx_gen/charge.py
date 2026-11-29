"""Generate the hold-to-charge sounds: audio/sfx/champions/<id>_<slot>_charge.wav.

Run from anywhere:  python3 tools/sfx_gen/charge.py <repo root>

A charge sound plays from the moment the key goes down and is cut when the
ability fires (core/audio.gd play_charge / stop_charge), so it lasts the
full charge time and keeps rising the whole way: a tap hears only its start.

salvor_r_charge: Reel In. Salvor's tug engine (the same chug as the kit's
motif) spinning up while the tow winch ratchets faster and whines higher,
ending on a held, straining tone that says "full".
"""
import os
import sys
import numpy as np
from synth import *  # noqa: F401,F403


def salvor_r_charge(d=1.5):
    n = int(SR * d)
    x = np.linspace(0.0, 1.0, n, endpoint=False)
    # Engine chug: pulse rate climbs 6 -> 22 Hz, pitch 45 -> 70 Hz.
    rate = 6.0 + 16.0 * x ** 1.3
    pulse = 0.5 + 0.5 * (np.sin(phase(rate)) > 0.0)
    eng = lp2(osc(45.0 + 25.0 * x, shape="saw") * pulse, 420) * 0.9
    # Winch whine: a detuned saw pair sweeping up, filtered.
    wf = 160.0 * (4.2 ** x)
    whine = lp2(osc(wf, shape="saw") + osc(wf * 1.01, shape="saw"), 2600) * 0.18 * (0.3 + 0.7 * x)
    # Ratchet: clicks at a rising rate.
    clicks = np.zeros(n)
    t, k = 0.0, 0
    click = bandpass(noise(0.02), 1800, 6000) * perc(int(SR * 0.02), decay=0.004)
    while t < d - 0.03:
        i = int(t * SR)
        clicks[i:i + len(click)] += click * (0.5 + 0.5 * t / d)
        t += 0.13 - 0.09 * (t / d)
        k += 1
    body = mix(drive(eng, 2.2) * 0.6, whine, clicks * 0.45)
    fade_in = np.clip(x * d / 0.04, 0.0, 1.0)
    tail = np.clip((d - x * d) / 0.03, 0.0, 1.0)
    return crush(body, 7, 2) * fade_in * tail


if __name__ == "__main__":
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    out = os.path.join(root, "audio", "sfx", "champions", "salvor_r_charge.wav")
    write(out, salvor_r_charge())
    print("wrote", out)
