"""Generate the menu sounds that go with the visual overhaul. (The maps'
ambience and the rubble are kits now: kits/maps.py and kits/structures.py.)

Run from anywhere:  python3 tools/sfx_gen/world.py <repo root> [name ...]
Needs numpy. Writes audio/sfx/world/<name>.wav:

- menu_gate_hum (loop: a soft sine drone, no buzz), menu_swap, pedestal_reveal: the 3D main menu's
  Relay gate hum and Voyager swap (ui/menu_scene_3d.gd) and Voyager
  select's pedestal reveal (ui/voyager_pedestal.gd).

Loops are written at 22.05 kHz (they are dark and soft, so nothing is lost)
and are seamless: every tone fits a whole number of cycles in the loop, and
the noise layers crossfade their tail into their head. Their .wav.import
files set loop_mode=2 (forward) so Godot loops them; keep that if you
re-import. One-shots are written at 44.1 kHz like every other sound.
"""
import os
import sys
import wave
import numpy as np
from synth import *  # noqa: F401,F403

S = {}
LOOPS = {}


def sfx(fn):
    S[fn.__name__] = fn
    return fn


def loop(seconds):
    """Marks a recipe as a seamless loop of `seconds`."""
    def wrap(fn):
        S[fn.__name__] = fn
        LOOPS[fn.__name__] = seconds
        return fn
    return wrap


def n_of(d):
    return int(SR * d)


def fit(f, length):
    """The nearest frequency to `f` with a whole number of cycles in `length` s."""
    return max(1, round(f * length)) / length


def tone(f, length, shape="sine"):
    return osc(fit(f, length), length, shape)


def lfo(rate, length, lo=0.0, hi=1.0, ph=0.0):
    """A slow sine between lo and hi that also loops cleanly."""
    t = np.arange(n_of(length)) / SR
    return lo + (hi - lo) * (0.5 + 0.5 * np.sin(2 * np.pi * fit(rate, length) * t + ph))


def wrap_tail(x, length, xfade=1.5):
    """Folds a layer longer than `length` back onto its head (equal power)
    so it loops: the head fades in from the sound that would have followed."""
    n = n_of(length)
    k = n_of(xfade)
    x = np.pad(x, (0, max(0, n + k - len(x))))
    out = x[:n].copy()
    w = np.linspace(0, np.pi / 2, k)
    out[:k] = x[:k] * np.sin(w) + x[n:n + k] * np.cos(w)
    return out


def write_loop(path, x, peak=0.7):
    """Writes a loop at 22.05 kHz (no trimming: the length is the loop)."""
    # Filter two copies end to end and keep the second, so the filter has
    # already run through the loop's tail when it reaches the head.
    x = lp2(np.tile(x, 2), 9000)[len(x):][::2]
    x = x - np.mean(x)
    m = np.max(np.abs(x))
    if m > 0:
        x = x * (peak / m)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR // 2)
        w.writeframes(data.tobytes())


# ------------------------------------------------------------ menus

H = 8.0


@loop(H)
def menu_gate_hum():
    """The Relay gate idling behind the menu: a soft, warm drone (pure sines,
    no mains-style 50/100 Hz hum, no harmonics or fizz, which read as a
    buzz under the title music), a slow swell and a faint airy breath."""
    drone = tone(55, H) * 0.5 + tone(82.5, H) * 0.18 + tone(110, H) * 0.12
    drone = drone * lfo(1 / 4, H, 0.75, 1.0)
    glow = (tone(220, H) + tone(330, H) * 0.6) * lfo(1 / 8, H, 0.0, 0.03, 1.0)
    air = wrap_tail(bandpass(noise(H + 2), 150, 700), H, 1.0) * lfo(1 / 2, H, 0.02, 0.05)
    return mix(drone, glow, air)


@sfx
def menu_swap():
    """The featured Voyager beaming out (rising suck) and the next one
    beaming in (falling shimmer), 0.35 s each like MenuScene3D.BEAM_TIME."""
    out_d = 0.38
    up = lp2(noise(out_d), sweep(400, 7000, out_d)) * np.linspace(0.2, 1.0, n_of(out_d)) ** 2 * 0.7
    upt = fm(sweep(220, 1320, out_d), 2.0, 1.5, None) * np.linspace(0.1, 1.0, n_of(out_d)) ** 2 * 0.25
    in_d = 0.6
    down = lp2(noise(in_d), sweep(6000, 500, in_d)) * perc(n_of(in_d), decay=0.2) * 0.5
    sparkle = sum(osc(f, in_d) for f in (1760, 2217, 2637)) * perc(n_of(in_d), decay=0.25) * 0.08
    pop = osc(sweep(300, 90, 0.12)) * perc(n_of(0.12), decay=0.04) * 0.5
    return space(mix(up, upt, at(mix(pop, down, sparkle), out_d - 0.02)), 0.3, 1.2)


@sfx
def pedestal_reveal():
    """A Voyager arriving on the select pedestal: a soft rising chime, a
    light thump as it lands, and the ring pulse swelling out."""
    d = 0.55
    chime = mix(*[at(osc(f, 0.4) * perc(n_of(0.4), decay=0.16) * 0.22, t)
                  for t, f in ((0.0, 880), (0.05, 1320), (0.1, 1760))])
    rise = lp2(noise(0.18), sweep(800, 5000, 0.18)) * np.linspace(0, 1, n_of(0.18)) * 0.25
    thump = osc(sweep(160, 60, 0.18)) * perc(n_of(0.18), decay=0.05) * 0.6
    ring = fm(sweep(600, 300, d), 1.5, 0.8, None) * env(n_of(d), 0.04, 0.2, 0.2, 0.25) * 0.08
    return space(mix(rise, at(thump, 0.12), at(chime, 0.12), at(ring, 0.14)), 0.25, 1.0)


@sfx
def voyager_entrance():
    """A Voyager stepping in as it is locked in: two steps under a rising
    breath of air, then a deep hit at 0.74 s with a metal shimmer over it.
    The times are VoyagerHero's (ui/voyager_hero.gd)."""
    step = mix(osc(sweep(120, 55, 0.09)) * perc(n_of(0.09), decay=0.03) * 0.35,
               lp2(noise(0.06), 2200) * perc(n_of(0.06), decay=0.015) * 0.2)
    air = lp2(noise(0.72), sweep(300, 4200, 0.72)) * np.linspace(0, 1, n_of(0.72)) ** 2.2 * 0.3
    boom = osc(sweep(130, 38, 0.7)) * perc(n_of(0.7), decay=0.24) * 0.85
    crack = lp2(noise(0.16), sweep(6000, 700, 0.16)) * perc(n_of(0.16), decay=0.04) * 0.4
    shine = mix(*[osc(f, 1.1) * perc(n_of(1.1), a=0.01, decay=d) * g
                  for f, d, g in ((523.3, 0.5, 0.1), (784.0, 0.42, 0.08), (1174.7, 0.3, 0.05), (2093.0, 0.16, 0.03))])
    return space(mix(at(step, 0.16), at(step, 0.46), air, at(boom, 0.74), at(crack, 0.74), at(shine, 0.75)), 0.3, 1.4)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..")
    only = set(sys.argv[2:])
    out = os.path.join(root, "audio", "sfx", "world")
    os.makedirs(out, exist_ok=True)
    for name, fn in S.items():
        if only and name not in only:
            continue
        path = os.path.join(out, name + ".wav")
        if name in LOOPS:
            x = fn()
            assert len(x) == n_of(LOOPS[name]), (name, len(x))
            write_loop(path, x)
        else:
            write(path, fn())
        print("wrote", name)


if __name__ == "__main__":
    main()
