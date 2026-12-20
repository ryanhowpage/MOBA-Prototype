"""Generate the world and menu sounds that go with the visual overhaul.

Run from anywhere:  python3 tools/sfx_gen/world.py <repo root> [name ...]
Needs numpy. Writes audio/sfx/world/<name>.wav:

- atmo_prime, atmo_delta, atmo_spire: quiet ambient loops for each map's
  atmosphere (visuals/map_atmosphere.gd). Relay Prime is a violet hull drone
  with a slow nebula breath, distant hull creaks and the river trickling; The
  Delta is warm machinery, a rumbling furnace draft and crackling embers;
  The Spire is cold high wind in gusts, glassy frost tones and a far sky
  whale call.
- rubble_crumble, rubble_settle: a structure breaking up and sinking
  (visuals/structure_debris.gd), then its chunks clattering to rest.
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


def events(length, times, make, rng_seed=0):
    """Scatters one-shot events (`make(rng)` returns a short sound) at `times`
    across a loop, wrapping their tails round to the start."""
    r = np.random.default_rng(rng_seed)
    n = n_of(length)
    out = np.zeros(n)
    for t in times:
        s = make(r)
        i = n_of(t)
        for j in range(0, len(s)):
            out[(i + j) % n] += s[j]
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


# ------------------------------------------------------------ map ambience
# Each loop is 16 s. Levels inside a loop are relative; core/audio.gd's MIX
# rows set how loud it plays (quiet, under the combat).

L = 16.0


@loop(L)
def atmo_prime():
    # Hull drone: low violet chord with slow beating, breathing with the nebula.
    drone = (tone(55, L) * 0.5 + tone(55.4, L) * 0.4 + tone(82.5, L) * 0.25 + tone(110.3, L) * 0.12)
    drone = drone * lfo(1 / 8, L, 0.65, 1.0)
    # Nebula breath: soft filtered air rising and falling twice a loop.
    air = lp2(noise(L + 2), 700)
    air = wrap_tail(air, L) * lfo(1 / 8, L, 0.2, 0.75, 1.2)
    hiss = bandpass(noise(L + 2), 3000, 7000)
    hiss = wrap_tail(hiss, L) * lfo(1 / 16, L, 0.02, 0.07, 2.0)

    # Distant hull creaks: low metal groans, far away (dark, echoed).
    def creak(r):
        d = 0.9
        f = sweep(r.uniform(140, 210), r.uniform(90, 130), d)
        g = fm(f, 2.01, 1.4 * env(n_of(d), 0.2, 0.4, 0.3, 0.3), d) * env(n_of(d), 0.25, 0.3, 0.4, 0.35)
        return space(lp2(g, 900) * 0.22, 0.5, 1.6)
    creaks = events(L, [2.7, 9.9, 13.1], creak, 3)

    # The river: small bubbles and trickle, very soft.
    def bubble(r):
        d = 0.06
        f = sweep(r.uniform(600, 1300), r.uniform(1300, 2400), d)
        return osc(f, shape="sine") * perc(n_of(d), decay=0.018) * r.uniform(0.03, 0.07)
    br = np.random.default_rng(5)
    bubbles = events(L, sorted(br.uniform(0, L, 55)), bubble, 6)
    trickle = bandpass(noise(L + 2), 900, 2600)
    trickle = wrap_tail(trickle, L) * lfo(1 / 4, L, 0.03, 0.06)
    return mix(drone * 0.55, air * 0.6, hiss, creaks, bubbles, trickle)


@loop(L)
def atmo_delta():
    # Furnace rumble: low warm drone with a slow machine throb.
    rumble = tone(41, L) * 0.5 + tone(61.5, L) * 0.22 + tone(123, L, "tri") * 0.05
    throb = lfo(1.25, L, 0.55, 1.0)
    rumble = rumble * throb
    draft = lp2(noise(L + 2), 420)
    draft = wrap_tail(draft, L) * lfo(1 / 16, L, 0.5, 0.9)

    # Machinery far off: a slow piston thump every 2 s.
    def piston(r):
        d = 0.5
        th = osc(sweep(90, 45, d)) * perc(n_of(d), decay=0.09)
        hs = bandpass(noise(0.35), 1800, 5000) * env(n_of(0.35), 0.05, 0.1, 0.3, 0.15) * 0.12
        return lp2(mix(th * 0.4, at(hs, 0.18)), 2500)
    pistons = events(L, [0.4 + 2.0 * k for k in range(8)], piston, 9)

    # Embers crackling on the draft.
    def ember(r):
        d = 0.02
        c = highpass(noise(d), 2500) * perc(n_of(d), decay=0.003)
        return c * r.uniform(0.05, 0.2)
    er = np.random.default_rng(12)
    embers = events(L, sorted(er.uniform(0, L, 70)), ember, 13)

    # A scrap clank now and then (metal settling in the heat).
    def clank(r):
        d = 0.7
        f = r.uniform(380, 620)
        c = fm(f, 2.76, 3 * perc(n_of(d), decay=0.05), d) * perc(n_of(d), decay=0.18)
        return space(lp2(c, 2400) * 0.12, 0.45, 1.4)
    clanks = events(L, [5.3, 11.8], clank, 14)
    return mix(rumble * 0.5, draft * 0.8, pistons, embers, clanks)


@loop(L)
def atmo_spire():
    # High wind in gusts: band-passed noise whose band and level sweep.
    gust = lfo(1 / 8, L, 0.0, 1.0, 0.5) ** 1.6
    wind_lo = wrap_tail(bandpass(noise(L + 2), 250, 900), L) * (0.25 + 0.5 * gust)
    wind_hi = wrap_tail(bandpass(noise(L + 2), 1400, 4200), L) * (0.04 + 0.22 * gust)
    whistle = (tone(880, L) * 0.4 + tone(1320, L) * 0.2) * (gust ** 3) * 0.05

    # Frost: glassy little high tones.
    def frost(r):
        d = 1.2
        f = r.choice([1568, 1760, 2093, 2349, 2637])
        g = (osc(f, d) + 0.4 * osc(f * 2.01, d)) * perc(n_of(d), a=0.03, decay=0.35)
        return space(g * 0.05, 0.5, 1.2)
    fr = np.random.default_rng(21)
    frosts = events(L, sorted(fr.uniform(0, L, 7)), frost, 22)

    # A sky whale far below: a long low call that bends up then down.
    def whale(r):
        d = 3.0
        n = n_of(d)
        f = 150 + 70 * np.sin(np.linspace(0, np.pi, n)) ** 1.5
        call = fm(f, 0.5, 0.8, None) * env(n, 0.7, 0.8, 0.6, 1.0)
        call = lp2(call, 700) * 0.35
        return space(echo(call, 0.37, 0.4, 0.35, 3), 0.55, 1.8)
    whales = events(L, [6.5], whale, 23)
    floor = tone(49, L) * 0.18 * lfo(1 / 16, L, 0.6, 1.0)
    return mix(wind_lo, wind_hi, whistle, frosts, whales, floor)


# ------------------------------------------------------------ structure rubble

@sfx
def rubble_crumble():
    """A tower, gate or core breaking up: cracks, a groan, and a long
    rumbling slide into the ground with debris pouring (about 2.3 s, the
    shudder plus the sink in StructureDebris)."""
    d = 2.4
    n = n_of(d)
    cracks = mix(*[at(highpass(noise(0.08), 1200) * perc(n_of(0.08), decay=0.02) * a, t)
                   for t, a in ((0.0, 0.9), (0.06, 0.6), (0.17, 0.75), (0.31, 0.5))])
    groan = fm(sweep(95, 48, 1.6), 1.5, 1.2 * perc(n_of(1.6), decay=0.6), None) * env(n_of(1.6), 0.08, 0.5, 0.5, 0.6)
    rumble = lp2(noise(d), sweep(380, 140, d)) * env(n, 0.15, 0.5, 0.65, 0.9) * 1.6
    sub = osc(sweep(55, 32, d)) * env(n, 0.2, 0.6, 0.5, 0.8) * 0.6
    rr = np.random.default_rng(31)
    pour = []
    for t in sorted(rr.uniform(0.3, 2.0, 26)):
        dd = rr.uniform(0.03, 0.09)
        f = rr.uniform(500, 1500)
        pour.append(at(lp2(fm(f, 1.41, 2.0, dd), 3000) * perc(n_of(dd), decay=dd * 0.35) * rr.uniform(0.08, 0.25), t))
    dust = bandpass(noise(d), 1500, 6000) * env(n, 0.4, 0.4, 0.4, 0.9) * 0.12
    return space(drive(mix(cracks, at(lp2(groan, 600) * 0.6, 0.05), rumble, sub, *pour, dust), 1.6), 0.25, 1.3)


@sfx
def rubble_settle():
    """The chunks landing and clattering to rest, then a dusty hiss."""
    rr = np.random.default_rng(41)
    hits = []
    t = 0.0
    for k in range(14):
        dd = rr.uniform(0.04, 0.12)
        f = rr.uniform(260, 900) * (1 - 0.03 * k)
        a = 0.6 * (0.86 ** k) * rr.uniform(0.6, 1.0)
        thunk = lp2(fm(f, 1.41, 1.6, dd), 2200) * perc(n_of(dd), decay=dd * 0.3)
        knock = lp2(noise(dd), 900) * perc(n_of(dd), decay=0.02) * 0.6
        hits.append(at((thunk + knock) * a, t))
        t += rr.uniform(0.03, 0.11) * (1 + 0.12 * k)
    d = t + 0.6
    hiss = bandpass(noise(d), 1200, 5000) * env(n_of(d), 0.05, 0.3, 0.25, 0.4) * 0.07
    thud = osc(sweep(80, 40, 0.3)) * perc(n_of(0.3), decay=0.08) * 0.5
    return space(mix(thud, *hits, hiss), 0.2, 1.0)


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
