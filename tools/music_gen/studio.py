"""Small offline studio: sampler (VSCO 2 CE, CC0), GM soundfont parts, analog-style synths, mixing."""
import glob, os, re, subprocess, tempfile
import numpy as np, soundfile as sf
from numba import njit
from scipy.signal import fftconvolve, butter, sosfilt, resample_poly
SR = 44100
LIB = os.environ.get("VSCO", os.path.expanduser("~/VSCO-2-CE")) + "/"
SF = os.environ.get("SOUNDFONT", "/usr/share/sounds/sf3/MuseScore_General_Full.sf3")
rng = np.random.default_rng(7)
PC = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)

def n(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    return PC[m[1]] + {"": 0, "#": 1, "b": -1}[m[2]] + 12 * (int(m[3]) + 1)
def hz(m): return 440.0 * 2 ** ((m - 69) / 12)

# ---------------------------------------------------------------- sampler
def f0(x, lo=25, hi=2500):
    x = x[:, None] if x.ndim == 1 else x
    x = x.mean(1); s = min(len(x) // 4, int(.25 * SR)); x = x[s:s + 32768]
    X = np.fft.rfft(x * np.hanning(len(x)), 1 << 17); ac = np.fft.irfft(np.abs(X) ** 2)
    a, b = int(SR / hi), int(SR / lo); ac = ac / ac[0]
    seg = ac[a:b]; pk = np.where((seg[1:-1] > seg[:-2]) & (seg[1:-1] >= seg[2:]))[0] + 1
    if not len(pk): return 0
    best = seg[pk].max(); k = pk[seg[pk] > .9 * best][0] + a
    y0, y1, y2 = ac[k - 1:k + 2]; return SR / (k + .5 * (y0 - y2) / (y0 - 2 * y1 + y2))

class Inst:
    """One articulation folder. Pitches come from the file names, fine-tuned by measuring."""
    cache = {}
    def __new__(cls, path, **k):
        if path not in cls.cache: cls.cache[path] = super().__new__(cls)
        return cls.cache[path]
    def __init__(self, path, tune=True):
        if hasattr(self, "s"): return
        self.s = []; self.rr = 0; raw = []
        for f in sorted(glob.glob(glob.escape(LIB + path) + "/*.wav")):
            m = re.search(r"_([A-G]#?)(-?\d)(?:_|\.)", os.path.basename(f))
            if not m: continue
            v = re.search(r"_v(\d)|_(pp|mf|f|p)(?:_|\.)", os.path.basename(f))
            vel = 2 if not v else int(v[1]) if v[1] else dict(p=1, pp=1, mf=2, f=3)[v[2]]
            x, sr = sf.read(f, dtype="float32", always_2d=True)
            if sr != SR: x = resample_poly(x, SR, sr, axis=0).astype("float32")
            if x.shape[1] == 1: x = np.repeat(x, 2, 1)
            e = np.abs(x).max(1); t = np.argmax(e > .06 * e.max()); x = x[max(0, t - 60):]
            nm = n(m[1] + m[2]); p = f0(x); raw.append([nm, vel, x, p])
        d = [69 + 12 * np.log2(p / 440) - nm for nm, _, _, p in raw if p > 0]
        self.oct = 12 * int(np.round(np.median(d) / 12))
        for nm, vel, x, p in raw:
            r = nm + self.oct
            if p > 0 and tune:
                c = 69 + 12 * np.log2(p / 440) - r; c -= 12 * np.round(c / 12)
                if abs(c) < .6: r += c
            rms = np.sqrt((x[:SR // 2] ** 2).mean()); self.s.append((r, vel, x / (rms + 1e-9) * .1))
        self.vels = sorted({s[1] for s in self.s})
    def note(self, m, dur, vel=.8, rel=.25, att=0.0):
        want = self.vels[min(len(self.vels) - 1, int(vel * len(self.vels)))]
        d = min(abs(s[0] - m) + 2.5 * abs(s[1] - want) for s in self.s)
        c = [s for s in self.s if abs(s[0] - m) + 2.5 * abs(s[1] - want) < d + .7]
        self.rr += 1; root, _, x, = c[self.rr % len(c)]
        r = 2 ** ((m - root) / 12); L = int((dur + rel) * SR); pos = np.arange(L) * r
        N = len(x) - 2
        if pos[-1] > N * .9 and N > SR:          # sustain: ping-pong over the steady middle
            a, b = N * .25, N * .75; o = pos > b; w = (pos[o] - b) % (2 * (b - a)); pos[o] = b - np.where(w < b - a, w, 2 * (b - a) - w)
        ok = pos < N; pos = np.minimum(pos, N); i = pos.astype(int); fr = (pos - i)[:, None].astype("float32")
        y = x[i] * (1 - fr) + x[i + 1] * fr; y[~ok] = 0
        R = int(rel * SR); y[-R:] *= (np.cos(np.linspace(0, np.pi, R)) * .5 + .5)[:, None].astype("float32")
        if att: A = int(att * SR); y[:A] *= np.linspace(0, 1, A)[:, None] ** 1.5
        return y * (.25 + .75 * vel)

def hit(name, gain=1., pitch=0, dur=None):
    x, sr = sf.read(LIB + "Percussion/" + name + ".wav", dtype="float32", always_2d=True)
    if x.shape[1] == 1: x = np.repeat(x, 2, 1)
    e = np.abs(x).max(1); x = x[max(0, np.argmax(e > .05 * e.max()) - 30):] / e.max()
    if pitch:
        p = np.arange(0, len(x) - 2, 2 ** (pitch / 12)); i = p.astype(int); f = (p - i)[:, None]; x = x[i] * (1 - f) + x[i + 1] * f
    if dur: L = min(len(x), int(dur * SR)); x = x[:L] * np.linspace(1, 0, L)[:, None] ** 1.5
    return (x * gain).astype("float32")

# ---------------------------------------------------------------- tracks
class Trk:
    def __init__(self, secs): self.a = np.zeros((int(secs * SR), 2), "float32")
    def put(self, t, y, g=1., pan=0.):
        i = int(t * SR)
        if i < 0: y = y[-i:]; i = 0
        L = min(len(y), len(self.a) - i)
        if L <= 0: return
        if y.ndim == 1: y = np.stack([y, y], 1)
        self.a[i:i + L] += y[:L] * g * np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)], "float32") * 1.414

def gm(notes, prog, secs, bank=0, reverb=False):
    """Render (t, midi, dur, vel) with the MuseScore General soundfont (MIT licence)."""
    import mido
    mf = mido.MidiFile(ticks_per_beat=960); tr = mido.MidiTrack(); mf.tracks.append(tr)
    tr.append(mido.MetaMessage("set_tempo", tempo=1000000)); tr.append(mido.Message("program_change", program=prog))
    ev = [(t, 1, m, v) for t, m, d, v in notes] + [(t + d, 0, m, 0) for t, m, d, v in notes]; last = 0
    for t, on, m, v in sorted(ev):
        k = int(t * 960); tr.append(mido.Message("note_on", note=int(m), velocity=int(v * 127) if on else 0, time=k - last)); last = k
    with tempfile.TemporaryDirectory() as d:
        mf.save(d + "/a.mid"); subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", "0.8", "-r", str(SR), "-F", d + "/a.wav", SF, d + "/a.mid"], check=True, capture_output=True)
        x, _ = sf.read(d + "/a.wav", dtype="float32", always_2d=True)
    y = np.zeros((int(secs * SR), 2), "float32"); L = min(len(x), len(y)); y[:L] = x[:L]; return y

# ---------------------------------------------------------------- synths
@njit(cache=True)
def _saw(f, ph, sr):
    y = np.empty(len(f)); p = ph
    for i in range(len(f)):
        d = f[i] / sr; p += d
        if p >= 1: p -= 1
        v = 2 * p - 1
        if p < d: t = p / d; v -= t + t - t * t - 1
        elif p > 1 - d: t = (p - 1) / d; v -= t * t + t + t + 1
        y[i] = v
    return y
@njit(cache=True)
def _svf(x, fc, q, sr, mode):
    y = np.empty(len(x)); a = 0.; b = 0.; k = 1 / q
    for i in range(len(x)):
        g = np.tan(np.pi * min(fc[i], sr * .45) / sr); a1 = 1 / (1 + g * (g + k)); a2 = g * a1; a3 = g * a2
        v3 = x[i] - b; v1 = a1 * a + a2 * v3; v2 = b + a2 * a + a3 * v3; a = 2 * v1 - a; b = 2 * v2 - b
        y[i] = v2 if mode == 0 else (x[i] - k * v1 - v2 if mode == 1 else v1)
    return y
def lp(x, fc, q=.707, mode=0):
    fc = np.broadcast_to(np.asarray(fc, float), (len(x),)).copy()
    if x.ndim == 1: return _svf(x.astype(float), fc, q, SR, mode)
    return np.stack([_svf(x[:, c].astype(float), fc, q, SR, mode) for c in (0, 1)], 1).astype("float32")
def hp(x, fc, q=.707): return lp(x, fc, q, 1)
def env(L, a, d, s, r):
    t = np.arange(L) / SR; e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / d))
    R = min(int(r * SR), L); e[-R:] *= np.linspace(1, 0, R) ** 1.5; return e
def saws(m, dur, voices=7, det=.12, a=.005, d=.3, s=.7, r=.12, fc=2500, fenv=0, fd=.25, q=.8, width=.9, sub=0., drive=0.):
    """Detuned saw stack through a swept low-pass; stereo."""
    L = int((dur + r) * SR); t = np.arange(L) / SR; out = np.zeros((L, 2))
    for i in range(voices):
        u = 0 if voices == 1 else 2 * i / (voices - 1) - 1
        f = hz(m + det * u + .015 * np.sin(2 * np.pi * (.3 + .13 * i) * t + i)); y = _saw(f, rng.random(), SR)
        p = u * width * (1 if i % 2 else -1); out[:, 0] += y * np.sqrt((1 - p) / 2); out[:, 1] += y * np.sqrt((1 + p) / 2)
    out /= np.sqrt(voices)
    if sub: out += sub * np.sin(2 * np.pi * hz(m - 12) * t)[:, None]
    if drive: out = np.tanh(out * (1 + drive)) / np.tanh(1 + drive)
    c = np.clip(fc + fenv * np.exp(-t / fd), 30, 18000)
    return (lp(out, c, q) * env(L, a, d, s, r)[:, None]).astype("float32")
def sine(m, dur, a=.01, r=.1, drive=0., d=9., s=1.):
    L = int((dur + r) * SR); y = np.sin(2 * np.pi * hz(m) * np.arange(L) / SR)
    if drive: y = np.tanh(y * drive) / np.tanh(drive)
    return (y * env(L, a, d, s, r)).astype("float32")
def bell(m, dur, bright=1.6, ratio=3.5, d=.6):
    """Glassy two-operator FM pluck."""
    L = int(dur * SR); t = np.arange(L) / SR; f = hz(m)
    y = np.sin(2 * np.pi * f * t + bright * np.exp(-t / (d * .35)) * np.sin(2 * np.pi * f * ratio * t)) + .3 * np.sin(4 * np.pi * f * 1.001 * t) * np.exp(-t / d)
    return (y * np.exp(-t / d) * np.minimum(1, t / .002) * np.minimum(1, (dur - t) / .02)).astype("float32")
def kick(f_hi=170, f_lo=47, dec=.32, click=.35, dur=.55):
    t = np.arange(int(dur * SR)) / SR; f = f_lo + (f_hi - f_lo) * np.exp(-t / .028)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / dec) * np.minimum(1, (dur - t) / .05)
    c = hp(rng.standard_normal(len(t)), 2500) * np.exp(-t / .004) * click; return np.tanh(1.6 * (y + c)).astype("float32")
def snare(tone=190, dec=.16, noise=.8, dur=.5):
    t = np.arange(int(dur * SR)) / SR; b = np.sin(2 * np.pi * (tone * t + 1.2 * np.exp(-t / .012))) * np.exp(-t / .09)
    w = rng.standard_normal((len(t), 2)); w = hp(lp(w, 9500), 900) * np.exp(-t / dec)[:, None] * noise
    return (np.tanh(1.5 * (b[:, None] * .8 + w * .7)) * np.minimum(1, (dur - t) / .03)[:, None]).astype("float32")
def hat(dec=.035, dur=.2, f=7500):
    t = np.arange(int(dur * SR)) / SR; w = hp(hp(rng.standard_normal((len(t), 2)), f), f) * np.exp(-t / dec)[:, None]; return (w * .5 * np.minimum(1, (dur - t) / .02)[:, None]).astype("float32")
def riser(dur, lo=300, hi=9000, g=.4):
    L = int(dur * SR); u = np.linspace(0, 1, L); w = rng.standard_normal((L, 2)); return (lp(w, lo * (hi / lo) ** u, 1.4, 2) * (u ** 2.2 * g * np.minimum(1, (1 - u) * 40))[:, None]).astype("float32")
def boom(dur=3.5, f=38, g=1.):
    t = np.arange(int(dur * SR)) / SR; y = np.sin(2 * np.pi * np.cumsum(f + 55 * np.exp(-t / .07)) / SR) * np.exp(-t / (dur * .28)); return (np.tanh(1.8 * y) * g * np.minimum(1, (dur - t) / .2)).astype("float32")

# ---------------------------------------------------------------- effects
def ir(sec=2.4, dark=4500, pre=.02, seed=1):
    r = np.random.default_rng(seed); L = int(sec * SR); t = np.arange(L) / SR; y = np.zeros((L, 2))
    for lo, hi, k in ((120, 700, 1.), (700, 2500, .85), (2500, 9000, .5)):
        y += sosfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), r.standard_normal((L, 2)), axis=0) * np.exp(-6.9 * t / (sec * k))[:, None]
    y = sosfilt(butter(1, dark, fs=SR, output="sos"), y, axis=0) * np.minimum(1, t / .012)[:, None]
    for d in (.011, .019, .027, .041): y[int(d * SR), r.integers(2)] += .8 * np.abs(y).max()
    y = np.concatenate([np.zeros((int(pre * SR), 2)), y]); return y / np.sqrt((y ** 2).sum(0).mean())
def rev(x, h, wet=.25):
    w = np.stack([fftconvolve(x[:, c], h[:, c])[:len(x)] for c in (0, 1)], 1); return (x + wet * hp(w.astype("float32"), 160)).astype("float32")
def delay(x, t, fb=.4, wet=.25, fc=3500):
    d = int(t * SR); out = x.copy(); y = lp(x, fc)
    for k in range(1, 7):
        y = y[:, ::-1] * (fb if k > 1 else 1); 
        if k * d >= len(x): break
        out[k * d:] += wet * y[:-k * d]
    return out
def duck(L, times, depth=.7, rel=.22):
    g = np.ones(L); t = np.arange(int(rel * 3 * SR)) / SR; c = 1 - depth * np.exp(-(t / rel) ** 1.6) * np.minimum(1, t / .004)
    for q in times:
        i = int(q * SR); k = min(len(c), L - i)
        if k > 0: g[i:i + k] = np.minimum(g[i:i + k], c[:k])
    return g[:, None].astype("float32")
@njit(cache=True)
def _follow(e, a, r):
    y = np.empty(len(e)); s = 0.
    for i in range(len(e)):
        s += (e[i] - s) * (a if e[i] > s else r); y[i] = s
    return y
def comp(x, th=-16, ratio=2.5, a=.015, r=.18, drive=0):
    e = _follow(np.abs(x).max(1).astype(float), 1 - np.exp(-1 / (a * SR)), 1 - np.exp(-1 / (r * SR)))
    db = 20 * np.log10(e + 1e-9); g = 10 ** (-np.maximum(0, db - th) * (1 - 1 / ratio) / 20); return (x * g[:, None]).astype("float32")
def limit(x, ceil=.89):
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = np.minimum(1, ceil / (np.abs(x).max(1) + 1e-9)); w = int(.006 * SR); g = uniform_filter1d(minimum_filter1d(g, 2 * w), w); return (x * g[:, None]).astype("float32")
def lufs(x):
    import pyloudnorm; return pyloudnorm.Meter(SR).integrated_loudness(x.astype(float))
def shelf(x, f, db):
    return (x + (10 ** (db / 20) - 1) * hp(x, f, .6)).astype("float32")
def master(stems, target=-14., air=3.):
    """stems: {name: (audio, dB relative to -20 LUFS)}. Levels every stem by loudness, glues, limits."""
    mix = 0; 
    for k, (x, db) in stems.items():
        L = lufs(x); mix = mix + x * 10 ** ((db - 20 - L) / 20)
    mix = shelf(hp(mix, 28), 3200, air); mix *= 10 ** ((-17 - lufs(mix)) / 20); mix = comp(mix, -14, 2.)
    for _ in range(3): mix = limit(mix * 10 ** ((target - lufs(mix)) / 20))
    return mix
def save(path, x):
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        sf.write(f.name, x, SR, subtype="PCM_24"); subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", f.name, "-c:a", "libmp3lame" if path.endswith("mp3") else "libvorbis", "-b:a" if path.endswith("mp3") else "-q:a", "192k" if path.endswith("mp3") else "6", path], check=True)
