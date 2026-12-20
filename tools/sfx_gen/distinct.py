"""How alike the Voyager ability sounds are (a check for the SFX pass).

Run:  python3 tools/sfx_gen/distinct.py <repo root> [--top N] [--max SIM]

Reads every audio/sfx/champions/<id>_<q|w|e|r|cq|cw|ce|cr>.wav, turns each
into a small fingerprint (tone color in 24 bands, how that color moves over
four time slices, the loudness curve and the length), and prints the most
alike pairs by cosine similarity of the standardized fingerprints. With
--max it exits 1 when any pair is more alike than SIM, so the pass can keep
"every ability sounds different" the way tests/ability_fx_distinct_smoke
keeps the visuals apart.
"""
import os
import re
import sys
import wave
import numpy as np

SLOT_RE = re.compile(r"^([a-z_]+?)_(q|w|e|r|cq|cw|ce|cr)\.wav$")
SR = 44100
EDGES = np.geomspace(80, 14000, 25)


def load(path):
    with wave.open(path, "rb") as w:
        x = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float32) / 32768
    return x


def bands(x):
    n = 2048
    if len(x) < n:
        x = np.pad(x, (0, n - len(x)))
    frames = np.lib.stride_tricks.sliding_window_view(x, n)[::1024] * np.hanning(n)
    spec = np.abs(np.fft.rfft(frames, axis=1)) ** 2
    freqs = np.fft.rfftfreq(n, 1 / SR)
    idx = np.digitize(freqs, EDGES) - 1
    out = np.zeros((len(frames), 24))
    for b in range(24):
        sel = idx == b
        if sel.any():
            out[:, b] = spec[:, sel].sum(axis=1)
    return out


def fingerprint(x):
    B = bands(x)
    total = B.sum(axis=1)
    logB = np.log10(B + 1e-9)
    weight = total / (total.sum() + 1e-12)
    color = (logB * weight[:, None]).sum(axis=0)
    color = color - color.mean()
    slices = []
    for seg in np.array_split(np.arange(len(B)), 4):
        if len(seg) == 0:
            slices.append(np.zeros(8))
            continue
        c = np.log10(B[seg].reshape(len(seg), 8, 3).sum(axis=2).sum(axis=0) + 1e-9)
        slices.append(c - c.mean())
    rms = np.sqrt(total + 1e-12)
    curve = np.interp(np.linspace(0, len(rms) - 1, 16), np.arange(len(rms)), rms)
    curve = curve / (curve.max() + 1e-12)
    dur = np.array([len(x) / SR])
    return np.concatenate([color, np.concatenate(slices) * 0.6, curve * 2.0, dur * 2.0])


def collect(root):
    d = os.path.join(root, "audio", "sfx", "champions")
    names, fps = [], []
    for f in sorted(os.listdir(d)):
        if SLOT_RE.match(f):
            names.append(f[:-4])
            fps.append(fingerprint(load(os.path.join(d, f))))
    return names, np.array(fps)


def similarity(F):
    Z = (F - F.mean(axis=0)) / (F.std(axis=0) + 1e-9)
    Z = Z / (np.linalg.norm(Z, axis=1, keepdims=True) + 1e-12)
    S = Z @ Z.T
    np.fill_diagonal(S, -1)
    return S


def main():
    args = sys.argv[1:]
    root = args[0] if args and not args[0].startswith("--") else os.path.join(os.path.dirname(__file__), "..", "..")
    top = int(args[args.index("--top") + 1]) if "--top" in args else 15
    cap = float(args[args.index("--max") + 1]) if "--max" in args else None
    names, F = collect(root)
    S = similarity(F)
    nn = S.max(axis=1)
    print(f"{len(names)} ability sounds; nearest-neighbor similarity mean {nn.mean():.3f}, max {nn.max():.3f}, "
          f">0.9: {(nn > 0.9).sum()}, >0.8: {(nn > 0.8).sum()}")
    iu = np.triu_indices(len(names), 1)
    order = np.argsort(-S[iu])[:top]
    for k in order:
        i, j = iu[0][k], iu[1][k]
        print(f"  {S[i, j]:.3f}  {names[i]}  ~  {names[j]}")
    if cap is not None and nn.max() > cap:
        sys.exit(1)


if __name__ == "__main__":
    main()
