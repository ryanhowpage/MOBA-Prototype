"""Paints art/fx/mote_sheet.png: every sprite the particles are drawn with
(visuals/mote_look.gd, visuals/shaders/fx_mote.gdshader).

    python3 tools/fx_sheet/mote_sheet.py [out.png]      (needs numpy and Pillow)

Eight cells across and four down, 128 pixels each, in the order of CELLS here
and in mote_look.gd. A cell is not a picture but four maps:
  red    how hot it is: the core that turns white and blooms
  green  the light on it, for solid pieces and smoke
  blue   grain: where it burns away first as it dies
  alpha  its shape
"""
import sys
import numpy as np
from PIL import Image

N, COLS, ROWS, SS = 128, 8, 4, 3
CELLS = ["dot", "spark", "smoke", "shard", "flash", "ring", "frame", "square",
         "hex", "star", "petal", "flake", "bolt", "tri", "plus", "link",
         "cross", "chevron", "slash", "hand", "shard2", "shard3", "", "",
         "cloud1", "cloud2", "cloud3", "cloud4", "cloud5", "cloud6"]

M = N * SS
axis = (np.arange(M) + 0.5) / M * 2.0 - 1.0
X, Y = np.meshgrid(axis, axis)          # Y grows downward, like the picture
R = np.hypot(X, Y)
ANG = np.arctan2(Y, X)


def sat(v):
    return np.clip(v, 0.0, 1.0)


def step(a, b, v):
    t = sat((v - a) / (b - a))
    return t * t * (3 - 2 * t)


def noise(freq, seed, octaves=4):
    """Soft value noise, 0 to 1."""
    rng = np.random.default_rng(seed)
    out, amp, total = np.zeros((M, M)), 1.0, 0.0
    for _ in range(octaves):
        g = rng.random((freq + 2, freq + 2))
        p = (np.arange(M) + 0.5) / M * freq
        i = p.astype(int)
        f = p - i
        f = f * f * (3 - 2 * f)
        a = g[i][:, i] * (1 - f) + g[i][:, i + 1] * f
        b = g[i + 1][:, i] * (1 - f) + g[i + 1][:, i + 1] * f
        out += amp * (a * (1 - f[:, None]) + b * f[:, None])
        total += amp
        amp *= 0.5
        freq *= 2
    out /= total
    return sat((out - out.min()) / (out.max() - out.min()))


GRAIN = noise(7, 5)
FADE = 1.0 - step(0.82, 0.97, np.maximum(np.abs(X), np.abs(Y)))   # clear by the edge


def cell(hot, light, shape, grain=GRAIN):
    big = np.stack([sat(hot), sat(light), sat(grain), sat(shape * FADE)], -1)
    return big.reshape(N, SS, N, SS, 4).mean((1, 3))


def seg(ax, ay, bx, by):
    t = sat(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2))
    return np.hypot(X - ax - (bx - ax) * t, Y - ay - (by - ay) * t)


def line(d, half):
    """A drawn line of light, from the distance `d` to its middle: a hot thread,
    a body around it and a glow that is soon gone."""
    body = 1.0 - step(half * 0.55, half * 1.25, d)
    glow = 0.34 * np.exp(-np.maximum(d - half * 0.6, 0) * 9.0)
    return cell(1.0 - step(0.0, half * 0.75, d), 0.6 + 0.4 * body, np.maximum(body, glow))


def solid(d, tilt=0.0):
    """A small plate, from its signed distance: a bevel lit from the upper left,
    a face with a slope of light on it and a thin glow."""
    gy, gx = np.gradient(d, 2.0 / M)
    edge = np.exp(-((d + 0.07) / 0.06) ** 2)
    lit = 0.5 - 0.32 * (0.6 * gx + 0.8 * gy) * edge - 0.22 * (0.6 * X + 0.8 * Y) + tilt
    body = 1.0 - step(-0.02, 0.03, d)
    glow = 0.22 * np.exp(-np.maximum(d, 0) * 11.0)
    return cell(0.75 * np.exp(-((d + 0.045) / 0.035) ** 2) * body, lit, np.maximum(body, glow))


def dot():
    return cell(np.exp(-(R / 0.17) ** 2), np.full_like(R, 0.7),
                0.9 * np.exp(-(R / 0.24) ** 2) + 0.34 * np.exp(-(R / 0.52) ** 2))


def spark():
    # Flies up the picture: a round hot nose, then a tail that thins to nothing.
    v = sat((Y + 0.86) / 1.72)                      # 0 at the nose, 1 at the tail's end
    wide = 0.56 * sat(v / 0.24) ** 0.7 * (1 - v) ** 0.9 + 0.02
    x = np.abs(X) / wide
    along = step(0.0, 0.05, v) * (1 - v) ** 0.7
    return cell(np.exp(-(x / 0.42) ** 2) * (1 - v) ** 1.3 * step(0.0, 0.05, v), np.full_like(R, 0.7),
                (0.85 * np.exp(-(x / 0.75) ** 2) + 0.25 * np.exp(-(X / 0.45) ** 2) * (1 - v)) * along)


def smoke(seed):
    """One billow of smoke, marched through a real cloud: a ball whose skin is
    pushed in and out by noise, lit from above and a little from the front."""
    n = N
    rng = np.random.default_rng(seed)
    freq = np.sqrt(sum(f ** 2 for f in np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n,
                                                   np.fft.rfftfreq(n) * n, indexing="ij")))

    def field(slope, low):
        power = np.where(freq < low, 0.0, 1.0 / np.maximum(freq, 1.0) ** slope)
        out = np.fft.irfftn(np.fft.rfftn(rng.standard_normal((n, n, n))) * power, s=(n, n, n), axes=(0, 1, 2))
        return out / out.std()

    ax = (np.arange(n) + 0.5) / n * 2 - 1
    z, y, x = np.meshgrid(ax, ax, ax, indexing="ij")     # y down, z away from us
    r = np.sqrt(x * x + y * y + z * z)
    # Folded noise makes round lumps with sharp creases between them.
    lumps = 1.0 - np.abs(field(2.5, 2)) * 0.95
    skin = 0.60 + 0.15 * lumps + 0.055 * field(2.2, 5)
    full = np.clip((skin - r) / 0.12, 0, 1)
    step_ = 2.0 / n
    above = np.cumsum(full, axis=1) * step_              # smoke between here and the light
    front = np.cumsum(full, axis=0) * step_
    light = 0.80 * np.exp(-above * 3.6) + 0.20 * np.exp(-front * 3.0) + 0.05
    thick = full * step_ * 9.0
    seen = np.exp(-(np.cumsum(thick, axis=0) - thick))
    part = seen * (1 - np.exp(-thick))
    shape = part.sum(0)
    lit = (part * light).sum(0) / np.maximum(shape, 1e-4)
    lit = np.where(shape > 0.02, lit, 0.5)
    grain = sat(0.5 + 0.22 * field(2.0, 3)[n // 2])
    edge = np.maximum(np.abs(ax)[None, :], np.abs(ax)[:, None])
    return np.stack([np.zeros((n, n)), sat(lit * 1.25), grain, sat(shape * (1 - step(0.86, 0.98, edge)))], -1)


def shard(seed):
    rng = np.random.default_rng(seed)
    # A splinter: a crooked long polygon, split into facets along its spine.
    pts = [(0.05, -0.92), (0.40, -0.28 + 0.2 * rng.random()), (0.30, 0.42), (-0.10, 0.92),
           (-0.42, 0.30 - 0.3 * rng.random()), (-0.26, -0.44)]
    d = np.full((M, M), -9.0)
    for i in range(6):
        (ax, ay), (bx, by) = pts[i], pts[(i + 1) % 6]
        n = np.array([by - ay, ax - bx]) / np.hypot(by - ay, ax - bx)
        d = np.maximum(d, (X - ax) * n[0] + (Y - ay) * n[1])
    spine = X - 0.10 * np.sin(Y * 3.0 + seed) - 0.05
    cut = Y - 0.35 * X * (1 if seed % 2 else -1) - 0.1
    lit = np.where(spine < 0, 0.80, 0.34) + np.where(cut < 0, 0.12, -0.08)
    body = 1.0 - step(-0.02, 0.02, d)
    ridge = np.exp(-(spine / 0.035) ** 2) * body
    rim = np.exp(-((d + 0.03) / 0.03) ** 2) * (spine < 0) * body
    return cell(0.6 * ridge + 0.7 * rim, lit, np.maximum(body, 0.12 * np.exp(-np.maximum(d, 0) * 12)))


def flash():
    # A soft heart and uneven points of light: no two the same length.
    rays = np.zeros_like(R)
    for k, (a, long, thin) in enumerate([(0.2, .95, 26), (1.15, .66, 20), (2.05, .86, 30), (2.95, .60, 18),
                                         (3.75, .92, 26), (4.6, .64, 22), (5.5, .80, 28)]):
        off = np.angle(np.exp(1j * (ANG - a)))
        rays = np.maximum(rays, np.exp(-(off * thin * (0.25 + R)) ** 2 * 0.5) * sat(1 - R / long) ** 1.4)
    heart = np.exp(-(R / 0.22) ** 2)
    return cell(np.maximum(heart, 0.75 * rays), np.full_like(R, 0.7),
                np.maximum(0.85 * heart + 0.42 * np.exp(-(R / 0.42) ** 2), rays * 0.9))


def star():
    d = R - (0.16 + 0.70 * (0.5 + 0.5 * np.cos(5 * ANG + np.pi / 2)) ** 5)
    body = 1 - step(-0.05, 0.05, d)
    return cell(np.exp(-(R / 0.26) ** 2) + 0.5 * step(0.02, 0.2, -d), 0.75 - 0.2 * Y,
                np.maximum(body, 0.38 * np.exp(-np.maximum(d, 0) * 7)))


def petal():
    d = (np.hypot(X / 0.42, Y / 0.88) - 1) * 0.4
    vein = np.exp(-(X / 0.03) ** 2) * (np.abs(Y) < 0.75)
    body = 1 - step(-0.02, 0.03, d)
    return cell(0.45 * vein * body + 0.35 * np.exp(-((d + 0.04) / 0.03) ** 2) * body,
                0.62 - 0.30 * X * 2 - 0.25 * Y - 0.12 * vein, np.maximum(body, 0.15 * np.exp(-np.maximum(d, 0) * 10)))


def flake():
    d = np.full((M, M), 9.0)
    for k in range(6):
        a = k * np.pi / 3
        c, s = np.cos(a), np.sin(a)
        d = np.minimum(d, seg(0, 0, 0.86 * c, 0.86 * s))
        for side in (-0.6, 0.6):
            cs, sn = np.cos(a + side), np.sin(a + side)
            d = np.minimum(d, seg(0.46 * c, 0.46 * s, 0.46 * c + 0.27 * cs, 0.46 * s + 0.27 * sn))
    return line(d, 0.055)


def bolt():
    pts = [(-0.10, -0.95), (0.22, -0.42), (-0.16, -0.10), (0.24, 0.26), (-0.06, 0.95)]
    d = np.full((M, M), 9.0)
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        d = np.minimum(d, seg(ax, ay, bx, by))
    d = np.minimum(d, seg(0.22, -0.42, 0.62, -0.18) + 0.02)
    d = np.minimum(d, seg(-0.16, -0.10, -0.58, 0.22) + 0.02)
    return line(d, 0.07)


def hexdist(r):
    return np.maximum(np.abs(X) * 0.866 + np.abs(Y) * 0.5, np.abs(Y)) - r


def paint(kind):
    box = np.maximum(np.abs(X), np.abs(Y))
    if kind == "dot": return dot()
    if kind == "spark": return spark()
    if kind.startswith("cloud"): return smoke(int(kind[-1]) * 7)
    if kind in ("", "smoke"): return np.zeros((N, N, 4))      # smoke is cloud1 to 6, the shader picks
    if kind.startswith("shard"): return shard({"shard": 1, "shard2": 2, "shard3": 5}[kind])
    if kind == "flash": return flash()
    if kind == "ring": return line(np.abs(R - 0.68), 0.10)
    if kind == "frame": return line(np.abs(box - 0.60), 0.10)
    if kind == "square": return solid(box - 0.52)
    if kind == "hex": return line(np.abs(hexdist(0.66)), 0.10)
    if kind == "star": return star()
    if kind == "petal": return petal()
    if kind == "flake": return flake()
    if kind == "bolt": return bolt()
    if kind == "tri": return solid(np.maximum(np.abs(X) * 0.866 - Y * 0.5, Y) - 0.42)
    if kind == "plus": return solid(np.minimum(np.maximum(np.abs(X) - 0.17, np.abs(Y) - 0.66),
                                               np.maximum(np.abs(Y) - 0.17, np.abs(X) - 0.66)))
    if kind == "link": return solid(np.abs(np.hypot(X / 0.5, Y / 0.85) - 1) * 0.45 - 0.08)
    if kind == "cross":
        v = np.maximum(np.abs(X), np.abs(np.abs(Y) - 0.62) - 0.26)
        h = np.maximum(np.abs(Y), np.abs(np.abs(X) - 0.62) - 0.26)
        return line(np.minimum(np.abs(R - 0.55), np.minimum(v, h)), 0.06)
    if kind == "chevron": return line(np.minimum(seg(0, -0.42, 0.66, 0.36), seg(0, -0.42, -0.66, 0.36)), 0.11)
    if kind == "slash":
        # A thin crescent, bright along its outer edge.
        d = np.maximum(R - 0.84, 0.86 - np.hypot(X + 0.34, Y + 0.34))
        body = 1 - step(-0.02, 0.03, d)
        rim = np.exp(-((R - 0.79) / 0.05) ** 2) * body
        return cell(rim, 0.5 + 0.5 * rim, np.maximum(body * (0.45 + 0.55 * rim), 0.2 * np.exp(-np.maximum(d, 0) * 10)))
    if kind == "hand":
        blade = np.maximum(np.abs(X) - (0.09 - 0.07 * sat((-Y + 0.15) / 0.9)), np.abs(Y + 0.35) - 0.55)
        hub = np.abs(np.hypot(X, Y - 0.28) - 0.13) - 0.06
        return solid(np.minimum(blade, hub), 0.1)
    raise KeyError(kind)


sheet = np.zeros((N * ROWS, N * COLS, 4))
for i, kind in enumerate(CELLS):
    y, x = divmod(i, COLS)
    sheet[y * N:(y + 1) * N, x * N:(x + 1) * N] = paint(kind)
Image.fromarray((sheet * 255 + 0.5).astype(np.uint8), "RGBA").save(sys.argv[1] if len(sys.argv) > 1 else "art/fx/mote_sheet.png", optimize=True)
