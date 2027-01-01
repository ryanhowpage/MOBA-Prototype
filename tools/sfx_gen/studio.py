"""Sound workshop for the new look: metal, ice, fire, chain, plasma and rooms.

synth.py builds sounds from plain oscillators. This module models what the new
models and effects are made of, so a sound says "a two-ton anchor hits deck
plating" and not "low beep plus noise":

  strike()   a struck object: a contact pulse ringing a bank of real modes
  chain()    many small links, each its own strike
  fire()     turbulent roar, flutter and crackle
  ice_*()    fractures, the falling "pew" a crack makes in thick ice, groans
  whoosh()   air moved by something heavy, with a pass-by
  plasma()   a confined, buzzing arc
  room()     a convolution reverb with a made-up hangar, cave or open deck
  master()   the same loudness for every sound of a kind (BS.1770 weighting)

Every function takes the sound's own random generator `r` first, seeded from
the sound's name (rng_for), so each file always comes out the same and
remaking one never changes another. Needs numpy and scipy.
"""
import math
import wave
import zlib
import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100


# ------------------------------------------------------------------ basics

def rng_for(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def n_of(d):
    return max(1, int(round(SR * d)))


def tt(d):
    return np.arange(n_of(d)) / SR


def line(d, *pts):
    """A curve through (seconds, value) points."""
    return np.interp(tt(d), [p[0] for p in pts], [p[1] for p in pts])


def glide(d, a, b, power=1.0):
    """Exponential sweep from a to b; power > 1 stays near a for longer."""
    x = np.linspace(0, 1, n_of(d)) ** power
    return a * (b / a) ** x


def decay(d, tau, attack=0.001):
    t = tt(d)
    return np.exp(-t / tau) * np.minimum(1.0, t / max(attack, 1e-5))


def bell(d, peak=0.5, sharp=2.0):
    """Swells to its loudest at `peak` (0..1 of the length) and falls away."""
    x = np.linspace(0, 1, n_of(d))
    up = np.clip(x / max(peak, 1e-3), 0, 1)
    dn = np.clip((1 - x) / max(1 - peak, 1e-3), 0, 1)
    return np.sin(np.minimum(up, dn) * math.pi / 2) ** sharp


def white(r, d):
    return r.standard_normal(n_of(d)) * 0.35


def pink(r, d):
    x = r.standard_normal(n_of(d) + 2000)
    y = lfilter([0.049922, -0.095993, 0.050613, -0.004409], [1, -2.494956, 2.017266, -0.522189], x)[2000:]
    return y / (np.std(y) + 1e-9) * 0.35


def _bw(x, kind, f, order):
    f = np.clip(np.atleast_1d(f) / (SR / 2), 1e-4, 0.98)
    return sosfilt(butter(order, f if len(f) > 1 else f[0], kind, output="sos"), x)


def lp(x, f, order=2):
    return _bw(x, "lowpass", f, order)


def hp(x, f, order=2):
    return _bw(x, "highpass", f, order)


def bp(x, lo, hi, order=2):
    return _bw(x, "bandpass", [lo, hi], order)


def sweep_filter(x, fc, q=0.8, mode="bp"):
    """State-variable filter whose cutoff follows the array `fc`."""
    g = np.tan(np.pi * np.clip(np.broadcast_to(fc, x.shape), 20, SR * 0.45) / SR).tolist()
    k, a, b = 1.0 / q, 0.0, 0.0
    out = [0.0] * len(x)
    pick = {"lp": 0, "bp": 1, "hp": 2}[mode]
    for i, v in enumerate(x.tolist()):
        gi = g[i]
        h = (v - (gi + k) * a - b) / (1.0 + gi * (gi + k))
        bnd = gi * h + a
        low = gi * bnd + b
        a, b = gi * h + bnd, gi * bnd + low
        out[i] = low if pick == 0 else (bnd * k if pick == 1 else h)
    return np.array(out)


def slow(r, d, hz, lo=0.0, hi=1.0):
    """A smooth random wander between lo and hi that turns about `hz` times a second."""
    k = max(4, int(d * hz * 2) + 4)
    pts = r.random(k)
    x = np.linspace(1, k - 2, n_of(d))
    i = x.astype(int)
    f = (1 - np.cos((x - i) * math.pi)) / 2
    return lo + (hi - lo) * (pts[i] * (1 - f) + pts[i + 1] * f)


def tone(f, d=None, shape="sine", ph=0.0):
    if np.isscalar(f):
        f = np.full(n_of(d), float(f))
    p = 2 * np.pi * np.cumsum(f) / SR + ph
    if shape == "sine":
        return np.sin(p)
    if shape not in ("saw", "square", "tri"):
        raise ValueError(f"Unknown tone shape: {shape!r}")
    # Band-limited waveforms: only partials below 15 kHz.
    out = np.zeros(len(p))
    top = int(min(60, 15000 / max(float(np.max(f)), 20.0)))
    for h in range(1, max(2, top + 1)):
        if shape != "saw" and h % 2 == 0:
            continue
        if shape == "tri":
            # Alternating odd harmonics with inverse-square amplitudes.
            out += np.sin(p * h) * ((1 if h % 4 == 1 else -1) / (h * h))
        else:
            out += np.sin(p * h) / h
    return out * (8 / np.pi**2 if shape == "tri" else 0.6)


def drive(x, amt=2.0):
    return np.tanh(x * amt) / math.tanh(amt)


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, start):
    return np.concatenate([np.zeros(max(0, int(SR * start))), x])


def cut(x, d, fade=0.02):
    x = x[:n_of(d)].copy()
    f = min(len(x), n_of(fade))
    x[-f:] *= np.linspace(1, 0, f)
    return x


# ------------------------------------------------------------------ struck things

## Mode ratios, how long the lowest rings (seconds at 100 Hz, shorter as pitch
## rises), and how much faster the high modes die.
MATERIAL = {
    "iron": ([1, 1.47, 2.09, 2.56, 3.39, 4.08, 5.21, 6.63, 8.12, 9.9], 1.1, 0.75),
    "plate": ([1, 1.19, 1.58, 1.93, 2.21, 2.71, 3.17, 3.62, 4.37, 5.03, 5.9, 7.1, 8.6], 0.55, 0.6),
    "steel": ([1, 2.76, 5.4, 8.93, 13.34], 1.6, 0.6),
    "bell": ([0.5, 1, 1.19, 1.5, 2, 2.51, 2.66, 3.01, 4.07, 5.2], 4.5, 0.85),
    "ice": ([1, 1.63, 2.31, 3.07, 3.93, 5.17, 6.7], 0.42, 0.45),
    "glass": ([1, 2.32, 4.25, 6.63, 9.38], 2.2, 0.6),
    "stone": ([1, 1.42, 1.93, 2.61, 3.2], 0.09, 0.4),
    "wood": ([1, 2.1, 3.4, 4.9], 0.10, 0.5),
}


def strike(r, mat, f0, d=0.6, hard=0.6, ring=1.0, spread=0.03):
    """`mat` struck once. `f0` is its lowest mode in Hz, `hard` 0..1 how hard
    the thing that hits it is (soft hits don't wake the high modes), `ring`
    stretches or damps the ringing."""
    ratios, tau100, damp = MATERIAL[mat]
    contact = 0.0004 + 0.004 * (1 - hard) ** 2
    c = n_of(contact)
    exc = np.zeros(n_of(d))
    exc[:c] = np.sin(np.linspace(0, math.pi, c)) ** 2
    k = min(len(exc), n_of(contact * 6))
    exc[:k] += r.standard_normal(k) * np.linspace(0.35, 0, k) * (0.3 + hard)
    out = np.zeros(len(exc))
    for i, q in enumerate(ratios):
        f = f0 * q * (1 + r.uniform(-spread, spread))
        if f > 15000:
            continue
        tau = ring * tau100 * (100.0 / f0) ** 0.45 * q ** -damp
        # A pair of nearly equal modes beats slowly, as real castings do.
        for det in ((1.0, 0.6), (1.0 + r.uniform(0.001, 0.006), 0.4)):
            p = math.exp(-1 / (SR * tau))
            w = 2 * math.pi * f * det[0] / SR
            y = lfilter([math.sin(w)], [1, -2 * p * math.cos(w), p * p], exc)
            out += y * det[1] * r.uniform(0.5, 1.0) / (1 + 0.25 * i)
    # Whatever still rings at the end is faded, or the cut would click.
    f = max(1, len(out) // 4)
    out[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return out / (np.max(np.abs(out)) + 1e-9)


def scatter(r, d, rate, make, amp=None, tau=None):
    """Grains from make(r) dropped at random. `rate` is grains a second (a
    number or a curve of (seconds, value) points); `amp` a curve; `tau` how
    uneven the grain sizes are (bigger: a few loud ones among many small)."""
    total = np.zeros(n_of(d + 0.6))
    rate = rate if isinstance(rate, list) else [(0, rate), (d, rate)]
    amp = amp or [(0, 1), (d, 1)]
    t, ts, tv = 0.0, [p[0] for p in rate], [p[1] for p in rate]
    while True:
        now = max(0.5, float(np.interp(t, ts, tv)))
        t += float(r.exponential(1.0 / now))
        if t >= d:
            break
        g = make(r) * float(np.interp(t, [p[0] for p in amp], [p[1] for p in amp]))
        g = g * min(3.0, float(r.exponential(tau or 0.6)) + 0.15)
        i = int(t * SR)
        g = g[:len(total) - i]
        total[i:i + len(g)] += g
    return total


def chain(r, d, rate=28, f0=1900, weight=1.0, amp=None, ring=0.6):
    """Links running over an edge or settling: small steel strikes."""
    def link(q):
        f = f0 * q.uniform(0.7, 1.5) / weight ** 0.5
        return mix(strike(q, "steel", f, 0.16, 0.8, 0.10 * ring), strike(q, "plate", f * 0.43, 0.10, 0.5, 0.22 * ring) * 0.7)
    return scatter(r, d, rate, link, amp) * 0.5


def ease_out(x, share=0.3):
    """Fades the end of `x`, for a sound still going when its time is up: a
    low tone cut short clicks."""
    f = max(1, int(len(x) * share))
    x = x.copy()
    x[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return x


def thump(d=0.5, f0=130, f1=42, tau=0.16, push=1.6):
    """The weight under a hit: a fast falling low tone, driven a little."""
    f = f1 + (f0 - f1) * np.exp(-tt(d) / 0.035)
    return ease_out(drive(tone(f) * decay(d, tau, 0.002), push))


def boom(r, d=1.2, f0=95, f1=30, tau=0.4):
    """An explosion's low body: a thump with a rumbling, dirty tail."""
    rum = lp(pink(r, d), 160, 3) * decay(d, tau * 1.3, 0.004) * slow(r, d, 14, 0.5, 1.2) * 3.0
    return ease_out(drive(mix(thump(d, f0, f1, tau, 1.8), rum), 1.5))


def smack(r, d=0.12, lo=300, hi=5000, tau=0.02):
    """The first crack of any contact: a very short noise burst."""
    return bp(white(r, d), lo, hi) * decay(d, tau, 0.0004) * 3.0


def rubble(r, d, f0=420, rate=None, mat="stone"):
    """Chips and grit thrown up and coming back down."""
    rate = rate or [(0, 90), (d * 0.4, 45), (d, 6)]
    return scatter(r, d, rate, lambda q: strike(q, mat, f0 * q.uniform(0.6, 3.2), 0.09, 0.7, 0.8),
                   [(0, 1), (d, 0.25)], 0.5) * 0.5


# ------------------------------------------------------------------ air and gas

def whoosh(r, d, lo=250, hi=1100, peak=0.55, q=1.1, body=0.5, sharp=2.0):
    """Something swung or flying past: noise whose color rises to the
    pass-by and drops behind it."""
    k = n_of(d * peak)
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo * 0.8, n_of(d) - k)]) if n_of(d) > k else np.geomspace(lo, hi, n_of(d))
    x = sweep_filter(pink(r, d), f, q) + body * sweep_filter(pink(r, d), f * 0.45, 0.9)
    return x * bell(d, peak, sharp) * 2.4


def gas(r, d, f=2600, q=0.7, amp=None, flutter=0.35):
    """Pressure let out of a valve."""
    fc = f * slow(r, d, 9, 0.8, 1.2)
    x = sweep_filter(white(r, d), fc, q) + 0.4 * hp(white(r, d), 5000)
    x = x * slow(r, d, 24, 1 - flutter, 1.0)
    return x * (line(d, *amp) if amp else 1.0) * 1.6


def cloth(r, d=0.22, heavy=0.5):
    """A coat or strap moving: a few soft folds of filtered noise."""
    out = np.zeros(n_of(d + 0.1))
    for _ in range(3):
        w = r.uniform(0.05, 0.12)
        g = bp(pink(r, w), 260 - 120 * heavy, 3400 - 1800 * heavy) * bell(w, r.uniform(0.25, 0.5), 1.5) * r.uniform(0.5, 1)
        i = n_of(r.uniform(0, max(0.01, d - w)))
        out[i:i + len(g)] += g[:len(out) - i]
    return out * 1.6


# ------------------------------------------------------------------ fire and plasma

def fire(r, d, size=1.0, amp=None, crackle=1.0):
    """Real flame: low turbulent roar, a fluttering body, hiss and crackle.
    size 0.3 is a hand flame, 1 a bonfire, 2 a furnace."""
    base = 420 / size ** 0.5
    flut = slow(r, d, 11 / size ** 0.4, 0.25, 1.0) * slow(r, d, 4, 0.6, 1.0)
    roar = lp(pink(r, d), 210 / size ** 0.3, 2) * 2.6 * min(1.4, size ** 0.5)
    body = sweep_filter(pink(r, d), base * slow(r, d, 13, 0.6, 2.0), 0.8) * 1.6
    hiss = hp(white(r, d), 3200) * 0.10 * slow(r, d, 18, 0.2, 1.0)
    x = (roar + body) * flut + hiss * flut ** 2
    if crackle > 0:
        def pop(q):
            f = q.uniform(900, 5200)
            w = q.uniform(0.003, 0.012)
            return bp(white(q, 0.03), f * 0.6, min(f * 1.7, 16000)) * decay(0.03, w, 0.0002) * 2.6
        x = mix(x, scatter(r, d, 16 * crackle, pop, None, 0.5)[:n_of(d)] * 0.55)
    return x * (line(d, *amp) if amp else 1.0)


def ignite(r, d=0.5, size=1.0):
    """Gas catching: air pulled in, then a soft low whoomp that opens up."""
    f = glide(d, 140 / size ** 0.3, 900, 0.6)
    air = sweep_filter(pink(r, d), f, 0.7, "lp") * decay(d, 0.16 * size, 0.018) * 3.2
    return mix(air, thump(d, 105, 48, 0.12 * size, 1.3) * 0.8)


def plasma(r, d, f=110, buzz=0.6, amp=None, wobble=7.0):
    """A confined arc: detuned hum, a buzz that tears, and a hot halo."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, wobble, 0.985, 1.015)
    hum = tone(f, shape="saw") + tone(f * 1.007, shape="saw", ph=1.0) + 0.6 * tone(f * 0.5)
    hum = sweep_filter(hum, f * 6 * slow(r, d, wobble, 0.7, 1.7), 1.6, "lp")
    tear = np.sign(tone(f * 1.003)) * bp(white(r, d), 1800, 7500) * slow(r, d, 22, 0.1, 1.0)
    x = hum * 0.4 + buzz * tear
    return x * (line(d, *amp) if amp else 1.0)


# ------------------------------------------------------------------ ice

def ice_crack(r, d=0.35, f0=1500, size=1.0, snaps=14):
    """A fracture running through ice: a burst of snaps, biggest first, each
    ringing the block."""
    out = np.zeros(n_of(d + 0.4))
    t = 0.0
    for i in range(snaps):
        a = (1.0 if i == 0 else r.uniform(0.15, 0.75)) * (1 - 0.6 * i / snaps)
        g = mix(strike(r, "ice", f0 * r.uniform(0.6, 2.2) / size, 0.14, 0.95, 0.5) * 0.7,
                bp(white(r, 0.03), 1500, 12000) * decay(0.03, 0.0035, 0.0002) * 2.6) * a
        k = n_of(t)
        if k >= len(out):
            break
        out[k:k + len(g)] += g[:len(out) - k]
        t += float(r.exponential(d / snaps)) + 0.002
    return out


def ice_chirp(r, d=0.22, top=7000, bottom=420, tau=0.07):
    """The falling "pew" a crack sends through thick ice: high notes travel
    faster, so they arrive first."""
    t = tt(d)
    f = bottom + (top - bottom) / (1 + t / 0.012) ** 1.35
    x = tone(f) + 0.45 * tone(f * 1.52, ph=0.7) + 0.25 * tone(f * 2.03)
    return x * decay(d, tau, 0.0008) * 0.6


def shards(r, d, rate=None, f0=2600, amp=None, ring=0.8, mat="ice"):
    """Splinters falling and tinkling."""
    rate = rate or [(0, 60), (d, 8)]
    return scatter(r, d, rate, lambda q: strike(q, mat, f0 * q.uniform(0.7, 2.6), 0.16, 0.9, 0.45 * ring), amp or [(0, 1), (d, 0.35)], 0.5) * 0.45


def groan(r, d, f=70, rough=0.5, amp=None, body=(180, 430, 910)):
    """Stick and slip: a glacier, a hull or a rope under load. The slips come
    unevenly and ring the thing's own hollow notes."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    ph = np.cumsum(f * slow(r, d, 5, 0.75, 1.3)) / SR
    k = np.nonzero(np.diff(np.floor(ph)) > 0)[0]
    x = np.zeros(n_of(d))
    x[k] = 1.0 + rough * r.standard_normal(len(k))
    x = lp(x, 2600, 2)
    y = sum(bp(x, c * 0.9, c * 1.12, 1) * (1.0 / (i + 1) ** 0.5) for i, c in enumerate(body))
    y = y / (np.max(np.abs(y)) + 1e-9)
    return y * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


# ------------------------------------------------------------------ machines and electricity

def motor(r, d, rpm, teeth=3.0, load=0.5, amp=None):
    """An engine or an electric drive. `rpm` in turns a second (a number or a
    curve), `teeth` the gear whine above it, `load` 0..1 how hard it works."""
    f = rpm if not np.isscalar(rpm) else np.full(n_of(d), float(rpm))
    f = f * slow(r, d, 6, 0.985, 1.015)
    pulse = lp(np.maximum(0, tone(f * 2)) ** 4 * (1 + 0.3 * tone(f)), 900)
    whine = lp(tone(f * teeth * 4, shape="saw"), 2400) * 0.16 + tone(f * teeth * 4.02) * 0.07
    grit = bp(pink(r, d), 160, 1500) * (0.4 + 0.6 * np.maximum(0, tone(f))) * (0.4 + load)
    x = drive(mix(pulse * 1.2, whine, grit), 1.0 + 1.5 * load)
    return x * line(d, *(amp or [(0, 0), (min(0.03, d / 4), 1), (d * 0.85, 1), (d, 0)]))


def drill(r, d, turns=14, bite=1.0, amp=None):
    """A toothed bit turning in rock: a motor under chewed stone."""
    f = turns if not np.isscalar(turns) else np.full(n_of(d), float(turns))
    gate = 0.35 + 0.65 * np.maximum(0, tone(f)) ** 2
    chew = bp(white(r, d), 500, 3600) * gate + bp(pink(r, d), 130, 700) * gate * 1.6
    chips = scatter(r, d, 45, lambda q: strike(q, "stone", q.uniform(500, 1900), 0.07, 0.9, 0.7))[:n_of(d)] * 0.5
    x = mix(motor(r, d, f * 3.2, 4.5, 0.8, [(0, 1), (d, 1)]) * 0.7, (chew * 0.9 + chips) * bite)
    return x * line(d, *(amp or [(0, 0), (min(0.04, d / 4), 1), (d * 0.8, 1), (d, 0)]))


def arc(r, d, size=1.0, amp=None):
    """Electricity jumping: a torn buzz that sputters, with sharp snaps."""
    buzz = np.sign(tone(slow(r, d, 30, 85, 135))) * bp(white(r, d), 900, 7000) * 0.7
    buzz = buzz * (slow(r, d, 45, 0.0, 1.0) ** 2)
    low = lp(tone(np.full(n_of(d), 100.0), shape="saw"), 700) * slow(r, d, 20, 0.2, 1.0) * 0.5 * size
    snaps = scatter(r, d, 24, lambda q: bp(white(q, 0.03), 1400, 9500) * decay(0.03, 0.003, 0.0002) * 2.0)[:n_of(d)]
    return mix(buzz, low, snaps) * line(d, *(amp or [(0, 1), (d, 0)]))


def suck(r, d, lo=120, hi=1500, power=3.0):
    """Air or gravity pulling in: swells and rises, and stops dead."""
    x = sweep_filter(pink(r, d), glide(d, lo, hi, 2.0), 1.6) + 0.5 * bp(pink(r, d), 70, 240)
    return x * (tt(d) / d) ** power


def gravity(r, d, f=46, amp=None):
    """Heavy space bending: slow beating low tones with a stony shiver."""
    x = tone(np.full(n_of(d), float(f)) * slow(r, d, 1.5, 0.96, 1.04)) + 0.7 * tone(np.full(n_of(d), f * 1.52)) + 0.35 * tone(np.full(n_of(d), f * 3.03))
    shiver = bp(pink(r, d), 260, 900) * slow(r, d, 9, 0.0, 1.0) * 0.5
    return drive(mix(x * 0.6 * slow(r, d, 5, 0.6, 1.0), shiver), 1.6) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def swarm(r, d, f=190, n=7, amp=None, spread=0.12, soft=2600):
    """Wings beating, each on its own note and wandering: bees or small drones."""
    x = np.zeros(n_of(d))
    for _ in range(n):
        g = f * (1 + spread * r.uniform(-1, 1)) * slow(r, d, 6, 0.94, 1.06)
        x += tone(g, shape="saw", ph=r.uniform(0, 6)) * slow(r, d, 5, 0.1, 1.0)
    return bp(x, 150, soft) / n ** 0.5 * 0.7 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


# ------------------------------------------------------------------ light and energy

def shimmer(r, d, notes, amp=None, density=22, mat="glass"):
    """A shield's sparkle: soft struck glass on the given notes (Hz)."""
    return scatter(r, d, density, lambda q: strike(q, mat, float(q.choice(notes)) * float(q.choice([1, 1, 2])), 0.5, 0.25, 0.35, 0.004),
                   amp or [(0, 0.3), (d * 0.4, 1), (d, 0.2)], 0.4) * 0.35


def swell(r, d, notes, amp=None, bright=900):
    """A warm held chord (each note three slightly spread voices)."""
    x = np.zeros(n_of(d))
    for f in notes:
        for c in (-0.004, 0.0, 0.005):
            x += tone(np.full(n_of(d), f * (1 + c)), shape="saw", ph=r.uniform(0, 6))
    x = lp(x / len(notes), bright, 2)
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.2)) * 0.5


# ------------------------------------------------------------------ rooms and level

_ROOM = {
    # length, how dark, how much, pre-delay, early reflections
    "deck": (0.55, 5200, 0.16, 0.008, 6),
    "hangar": (1.5, 3400, 0.24, 0.018, 9),
    "cave": (1.9, 4600, 0.26, 0.022, 7),
    "tight": (0.22, 6500, 0.14, 0.003, 5),
}


def room(r, x, kind="deck", wet=None):
    """Puts `x` in a place. The room is random noise that dies away, the
    treble first, behind a few early echoes."""
    d, dark, w, pre, early = _ROOM[kind]
    w = w if wet is None else wet
    ir = r.standard_normal(n_of(d))
    t = tt(d)
    tail = lp(ir, dark, 1) * np.exp(-t * 6.9 / d) + 0.6 * lp(ir, dark * 0.25, 1) * np.exp(-t * 4.6 / d)
    for _ in range(early):
        tail[n_of(r.uniform(0.004, 0.05))] += r.uniform(2, 5) * r.choice([-1, 1])
    tail /= math.sqrt(np.sum(tail ** 2)) + 1e-9
    y = hp(fftconvolve(x, tail), 120, 1)
    return mix(x * (1 - w * 0.4), at(y * w * 1.5, pre))


def _k_weight(x):
    k = math.tan(math.pi * 1681.97 / SR)
    vh, q = 10 ** (3.99984 / 20), 0.70717
    vb, a0 = vh ** 0.49967, 1 + k / q + k * k
    y = lfilter([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
                [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x)
    k, q = math.tan(math.pi * 38.135 / SR), 0.50033
    a0 = 1 + k / q + k * k
    return lfilter([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], y)


def loudness(x, window=0.2):
    """The loudest `window` seconds in LUFS: how loud a short sound seems."""
    y = _k_weight(x)
    n = n_of(window)
    y = np.pad(y, (0, max(0, n - len(y)) + 1))
    c = np.cumsum(np.concatenate([[0.0], y * y]))
    return -0.691 + 10 * math.log10(float(np.max(c[n:] - c[:-n])) / n + 1e-12)


def limit(x, ceiling=0.89):
    """Holds the peaks under `ceiling` with a 3 ms look-ahead, so a hit keeps
    its snap instead of clipping."""
    n = n_of(0.003)
    need = np.minimum(1.0, ceiling / (np.abs(x) + 1e-9))
    pad = np.pad(need, (n, n), constant_values=1.0)
    low = np.min(np.lib.stride_tricks.sliding_window_view(pad, 2 * n + 1), axis=1)
    rel = math.exp(-1 / (SR * 0.05))
    g, out = 1.0, [0.0] * len(low)
    for i, v in enumerate(low.tolist()):
        g = v if v < g else v + (g - v) * rel
        out[i] = g
    gain = np.convolve(np.pad(out, (n, n), mode="edge"), np.ones(2 * n + 1) / (2 * n + 1), "valid")
    return np.clip(x * gain, -ceiling, ceiling)


def balance(x, most=5.0):
    """Turns the low end down until no more than `most` dB of the loudness is
    lost on laptop speakers, which play nothing under about 250 Hz."""
    low = lp(x, 200, 2)
    rest = x - low
    for g in np.linspace(1.0, 0.1, 19):
        y = rest + low * g
        if loudness(y) - loudness(hp(y, 250, 4)) <= most:
            return y
    return y


def vary(r, x, i=1):
    """`x` as another take of the same thing: a little faster or slower (every
    second take the other way), brighter or duller, with another part of the
    body speaking up. Timing moves by 5% at most, so it still fits the move."""
    rate = 1 + (1 if i % 2 else -1) * r.uniform(0.02, 0.05)
    n = max(2, int(len(x) / rate))
    y = np.interp(np.arange(n) * rate, np.arange(len(x)), x)
    # Ordinary one-way filters: an FFT curve here would ring before the hit
    # and wrap the ringing round to the end of the file.
    bright = r.uniform(-1, 1)
    low = lp(y, 900, 1)
    y = low * 10 ** (-3 * bright / 20) + (y - low) * 10 ** (3 * bright / 20)
    for lo, hi in ((200, 600), (800, 2300), (2700, 7000)):
        y = _peak(y, r.uniform(lo, hi), r.uniform(-5, 5))
    return y


def _peak(x, f, db, q=1.4):
    """One band of an equalizer: `db` more or less around `f`."""
    a, w = 10 ** (db / 40), 2 * math.pi * f / SR
    k = math.sin(w) / (2 * q)
    return lfilter([1 + k * a, -2 * math.cos(w), 1 - k * a], [1 + k / a, -2 * math.cos(w), 1 - k / a], x)


def master(x, lufs=-12.0, top=11000, silent_tail=0.0):
    """The last step for every sound: no rumble below hearing, no shrill top,
    the same loudness as every other sound of its kind."""
    x = balance(lp(hp(x - np.mean(x), 32, 2), top, 1))
    x = x / (np.max(np.abs(x)) + 1e-9)
    for _ in range(4):
        x = limit(x * 10 ** ((lufs - loudness(x)) / 20))
    if silent_tail:
        # Keep the authored cutoff and fade. Filters can ring into the rest.
        end = max(0, len(x) - n_of(silent_tail))
        fade = min(end, n_of(0.001))
        x[end - fade:end] *= np.linspace(1, 0, fade)
        x[end:] = 0
        return x
    # The tail ends 48 dB under the peak: past that a fight covers it, and a
    # finished sound frees its voice.
    idx = np.nonzero(np.abs(x) > 0.0035)[0]
    x = x[:idx[-1] + 1] if len(idx) else x
    f = min(len(x), n_of(0.08))
    x[-f:] *= np.linspace(1, 0, f)
    return x


def master_loop(x, lufs, join=0.6, top=9000):
    """A seamless loop: the end is faded over the beginning."""
    x = lp(hp(x - np.mean(x), 32, 2), top, 1)
    k = n_of(join)
    a = np.sqrt(np.linspace(0, 1, k))
    y = x[:-k].copy()
    y[:k] = y[:k] * a + x[-k:] * a[::-1]
    y = y / (np.max(np.abs(y)) + 1e-9)
    g = 10 ** ((lufs - loudness(np.tile(y, 2), 1.0)) / 20)
    return np.clip(np.tanh(y * g / 0.89) * 0.89, -0.89, 0.89)


def write(path, x):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def thud(d=0.5, f0=130, f1=42, tau=0.16, push=1.6):
    """thump(), eased to silence: a short one stops dead and clicks when
    nothing rings over its end."""
    x = thump(d, f0, f1, tau, push)
    f = len(x) // 2
    x[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return x


def burst(r, d=1.2, f0=95, f1=30, tau=0.4):
    """boom(), eased to silence for the same reason."""
    x = boom(r, d, f0, f1, tau)
    f = len(x) // 2
    x[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return x
