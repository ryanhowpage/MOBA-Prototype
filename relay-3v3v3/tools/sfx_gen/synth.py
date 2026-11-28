"""Tiny synth toolkit for the Ryan's Relay sound effects (numpy only).

Every sound is built from oscillators, noise, envelopes, filters and a small
echo, so nothing is sampled from anywhere: it is all original and can be
regenerated or retuned by editing gen.py.
"""
import numpy as np
import wave

SR = 44100
rng = np.random.default_rng(7)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def sweep(f0, f1, dur, curve="exp"):
    """Instantaneous frequency from f0 to f1 over dur seconds."""
    x = np.linspace(0.0, 1.0, int(SR * dur), endpoint=False)
    if curve == "exp":
        return f0 * (f1 / f0) ** x
    return f0 + (f1 - f0) * x


def phase(freq):
    """Integrate a frequency array (or scalar with length) into phase."""
    return 2 * np.pi * np.cumsum(freq) / SR


def osc(freq, dur=None, shape="sine", pw=0.5):
    if np.isscalar(freq):
        freq = np.full(int(SR * dur), float(freq))
    ph = phase(freq)
    cyc = (ph / (2 * np.pi)) % 1.0
    if shape == "sine":
        return np.sin(ph)
    if shape == "saw":
        return 2 * cyc - 1
    if shape == "square":
        return np.where(cyc < pw, 1.0, -1.0)
    if shape == "tri":
        return 2 * np.abs(2 * cyc - 1) - 1
    raise ValueError(shape)


def fm(carrier, ratio, index, dur=None):
    """Two-operator FM. carrier may be an array of frequencies; index may be an array."""
    if np.isscalar(carrier):
        carrier = np.full(int(SR * dur), float(carrier))
    mod = np.sin(phase(carrier * ratio)) * index
    return np.sin(phase(carrier) + mod)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def env(n, a=0.005, d=0.1, s=0.0, r=0.1, hold=0.0):
    """ADSR envelope of exactly n samples (sustain fills the gap)."""
    a_n, d_n, r_n, h_n = (int(SR * x) for x in (a, d, r, hold))
    s_n = max(0, n - a_n - d_n - r_n - h_n)
    e = np.concatenate([
        np.linspace(0, 1, a_n, endpoint=False),
        np.ones(h_n),
        np.linspace(1, s, d_n, endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, r_n),
    ])
    if len(e) < n:
        e = np.pad(e, (0, n - len(e)))
    return e[:n]


def perc(n, a=0.002, decay=0.15):
    """Fast attack, exponential decay."""
    t = np.arange(n) / SR
    e = np.exp(-t / max(decay, 1e-4))
    a_n = max(1, int(SR * a))
    e[:a_n] *= np.linspace(0, 1, a_n)
    return e


def lowpass(x, cutoff):
    """One-pole lowpass; cutoff may be an array (for sweeps)."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    k = 1 - np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k[i] * (x[i] - acc)
        y[i] = acc
    return y


def lp2(x, cutoff):
    return lowpass(lowpass(x, cutoff), cutoff)


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


def crush(x, bits=6, hold=2):
    """Bit and sample-rate reduction for a digital edge."""
    q = 2 ** (bits - 1)
    y = np.round(x * q) / q
    if hold > 1:
        y = np.repeat(y[::hold], hold)[: len(x)]
    return y


def drive(x, amt=2.0):
    return np.tanh(x * amt) / np.tanh(amt)


def echo(x, delay=0.11, fb=0.35, mix=0.3, taps=4):
    d = int(SR * delay)
    out = np.pad(x, (0, d * taps))
    wet = np.zeros_like(out)
    g = 1.0
    for k in range(1, taps + 1):
        g *= fb
        wet[d * k: d * k + len(x)] += x * g
    return out + wet * mix / max(fb, 1e-3)


def space(x, mix=0.22, size=1.0):
    """Cheap roomy tail: a few comb delays, darkened."""
    delays = [0.0297, 0.0371, 0.0411, 0.0437]
    tail = int(SR * 0.5 * size)
    out = np.pad(x, (0, tail))
    wet = np.zeros_like(out)
    for dl in delays:
        d = int(SR * dl * size)
        buf = np.zeros_like(out)
        buf[: len(out)] = out
        for k in range(1, 8):
            seg = out[: len(out) - d * k] * (0.62 ** k)
            buf[d * k:] += seg
        wet += buf
    wet = lowpass(wet / len(delays), 4500)
    return out * (1 - mix) + wet * mix


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x, start):
    """Delay a sound by `start` seconds."""
    return np.pad(x, (int(SR * start), 0))


def fade_out(x, dur=0.01):
    n = min(len(x), int(SR * dur))
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def normalize(x, peak=0.89):
    x = x - np.mean(x)
    m = np.max(np.abs(x))
    return x if m == 0 else x * (peak / m)


def trim(x, floor=0.0015):
    idx = np.where(np.abs(x) > floor)[0]
    if len(idx) == 0:
        return x
    return fade_out(x[: idx[-1] + 1], 0.01)


def write(path, x, peak=0.89):
    x = trim(normalize(x, peak))
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
