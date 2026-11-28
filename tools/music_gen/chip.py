"""A tiny 8-bit music engine: two pulse channels, a triangle and a noise
channel, like an old home console. Numpy only.

A track is a tempo plus one note list per channel. Notes are written as
text, one bar per string: "A4 . C5 . E5 - - ." where each token is one
step (a 16th note by default). A note name starts a note, "-" holds the
previous one, "." is silence. Drums use k (kick), s (snare), h (hat),
o (open hat) and "." for rest.
"""
import numpy as np

SR = 44100
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def freq(name):
    """'A4', 'C#5', 'Bb3' -> Hz."""
    n = NAMES[name[0]]
    i = 1
    if name[i] == "#":
        n += 1; i += 1
    elif name[i] == "b":
        n -= 1; i += 1
    octave = int(name[i:])
    midi = 12 * (octave + 1) + n
    return 440.0 * 2 ** ((midi - 69) / 12)


def parse(bars):
    """Bar strings -> list of (step, length_in_steps, note_or_None)."""
    tokens = []
    for b in bars:
        tokens += b.split()
    events = []
    for i, t in enumerate(tokens):
        if t == "-":
            if events and events[-1][2] is not None and events[-1][0] + events[-1][1] == i:
                s, l, n = events[-1]
                events[-1] = (s, l + 1, n)
            continue
        if t == ".":
            continue
        events.append((i, 1, t))
    return events, len(tokens)


def quantize_vol(x, levels=16):
    """4-bit volume steps, like the hardware."""
    return np.round(x * (levels - 1)) / (levels - 1)


def pulse(f, n, duty):
    ph = (np.arange(n) * f / SR) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def triangle(f, n):
    """The stepped 4-bit triangle of old consoles."""
    ph = (np.arange(n) * f / SR) % 1.0
    tri = 2 * np.abs(2 * ph - 1) - 1
    return np.round(tri * 7.5) / 7.5


_lfsr_cache = {}


def lfsr_noise(n, rate, short=False):
    """15-bit LFSR noise clocked at `rate` Hz (short mode sounds metallic)."""
    key = (rate, short)
    if key not in _lfsr_cache:
        reg = 1
        bits = np.empty(32767, dtype=np.float64)
        tap = 6 if short else 1
        for i in range(32767):
            fb = (reg & 1) ^ ((reg >> tap) & 1)
            reg = (reg >> 1) | (fb << 14)
            bits[i] = 1.0 if reg & 1 else -1.0
        _lfsr_cache[key] = bits
    bits = _lfsr_cache[key]
    idx = (np.arange(n) * rate / SR).astype(int) % len(bits)
    return bits[idx]


def env_decay(n, attack=0.002, decay=0.25, sustain=0.6, release=0.03):
    t = np.arange(n) / SR
    e = sustain + (1 - sustain) * np.exp(-t / max(decay, 1e-4))
    a = max(1, int(SR * attack))
    e[:a] *= np.linspace(0, 1, a)
    r = min(n, int(SR * release))
    if r > 0:
        e[-r:] *= np.linspace(1, 0, r)
    return e


def render_tone(events, total_steps, step_len, kind, vol, duty=0.5, gate=0.9,
                decay=0.25, sustain=0.6, vibrato=0.0, arp=None, slide=False):
    """Renders a melodic channel; notes that run past the loop end wrap."""
    total = int(round(total_steps * step_len))
    out = np.zeros(total)
    for step, length, name in events:
        notes = name.split("+")  # "A4+C5+E5" = fast arpeggio
        n = int(length * step_len * gate)
        if n <= 0:
            continue
        if len(notes) > 1:
            fs = [freq(x) for x in notes]
            seg = max(1, int(SR / 60))  # 60 Hz arpeggio, the classic chord trick
            fcurve = np.array([fs[(i // seg) % len(fs)] for i in range(n)])
        else:
            fcurve = np.full(n, freq(notes[0]))
        if vibrato and n > SR * 0.25:
            t = np.arange(n) / SR
            depth = np.clip((t - 0.18) / 0.2, 0, 1) * vibrato
            fcurve = fcurve * (1 + depth * np.sin(2 * np.pi * 5.5 * t))
        ph = np.cumsum(fcurve) / SR % 1.0
        if kind == "pulse":
            w = np.where(ph < duty, 1.0, -1.0)
        else:
            tri = 2 * np.abs(2 * ph - 1) - 1
            w = np.round(tri * 7.5) / 7.5
        e = env_decay(n, decay=decay, sustain=sustain)
        if kind == "pulse":
            e = quantize_vol(e)
        seg = w * e * vol
        start = int(round(step * step_len))
        end = start + n
        if end <= total:
            out[start:end] += seg
        else:
            k = total - start
            out[start:] += seg[:k]
            out[: n - k] += seg[k:]
    return out


def render_drums(bars, step_len, vol):
    tokens = []
    for b in bars:
        tokens += b.split()
    total = int(round(len(tokens) * step_len))
    out = np.zeros(total)
    for i, t in enumerate(tokens):
        if t == ".":
            continue
        start = int(round(i * step_len))
        for c in t:
            if c == "k":
                n = int(SR * 0.12)
                tt = np.arange(n) / SR
                f = 160 * np.exp(-tt * 28) + 45
                ph = np.cumsum(f) / SR % 1.0
                tri = np.round((2 * np.abs(2 * ph - 1) - 1) * 7.5) / 7.5
                seg = tri * quantize_vol(np.exp(-tt * 22)) * 1.0
                seg += lfsr_noise(n, 8000) * quantize_vol(np.exp(-tt * 90)) * 0.25
            elif c == "s":
                n = int(SR * 0.16)
                tt = np.arange(n) / SR
                seg = lfsr_noise(n, 11000) * quantize_vol(np.exp(-tt * 18)) * 0.6
                ph = (np.arange(n) * 190 / SR) % 1.0
                seg += np.where(ph < 0.5, 1, -1) * quantize_vol(np.exp(-tt * 45)) * 0.25
            elif c == "h":
                n = int(SR * 0.04)
                tt = np.arange(n) / SR
                seg = lfsr_noise(n, 30000, short=True) * quantize_vol(np.exp(-tt * 110)) * 0.3
            elif c == "o":
                n = int(SR * 0.14)
                tt = np.arange(n) / SR
                seg = lfsr_noise(n, 30000, short=True) * quantize_vol(np.exp(-tt * 22)) * 0.25
            elif c == "c":  # crash
                n = int(SR * 0.7)
                tt = np.arange(n) / SR
                seg = lfsr_noise(n, 22000) * quantize_vol(np.exp(-tt * 4.5)) * 0.35
            else:
                continue
            seg = seg * vol
            end = start + len(seg)
            if end <= total:
                out[start:end] += seg
            else:
                k = total - start
                out[start:] += seg[:k]
                out[: len(seg) - k] += seg[k:]
    return out


def dc_block(x, r=0.995):
    y = np.empty_like(x)
    prev_x = prev_y = 0.0
    for i in range(len(x)):
        prev_y = x[i] - prev_x + r * prev_y
        prev_x = x[i]
        y[i] = prev_y
    return y


def soften(x, cutoff=9000):
    """A gentle one-pole lowpass, like a TV speaker taking the edge off."""
    k = 1 - np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k * (x[i] - acc)
        y[i] = acc
    return y


def master(channels, peak=0.85):
    mixd = sum(channels)
    mixd = dc_block(soften(mixd))
    m = np.max(np.abs(mixd))
    return mixd * (peak / m) if m > 0 else mixd


def stereo(channels_with_pan, peak=0.85):
    """[(signal, pan -1..1)] -> (n, 2) array, softly panned like a stereo remaster."""
    n = max(len(s) for s, _ in channels_with_pan)
    L = np.zeros(n); R = np.zeros(n)
    for s, p in channels_with_pan:
        L[: len(s)] += s * (1 - max(p, 0) * 0.6)
        R[: len(s)] += s * (1 + min(p, 0) * 0.6)
    out = np.stack([dc_block(soften(L)), dc_block(soften(R))], axis=1)
    m = np.max(np.abs(out))
    return out * (peak / m) if m > 0 else out
