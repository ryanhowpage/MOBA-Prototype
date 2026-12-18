"""Step 2 of the blended-body bake (see README.md).

Reads a parts JSON from export_parts.tscn and writes a body JSON: one smooth
mesh made of the Voyager's main body parts, with vertex colors and bone
weights (one bone per replaced part). Each animated group of parts (the parts
under one pivot) is meshed on its own, so limbs never fuse to the torso along
their sides; at each joint the group grows a short collar that blends into
the neighbouring group and is weighted to it, so the skin bends there.

    python3 -I tools/blended_bodies/bake.py parts.json body.json

Needs numpy, scikit-image and fast-simplification (pip install ...).
"""
import json
import sys

import numpy as np
import fast_simplification
from skimage.measure import marching_cubes

RES = 0.012          # Grid step (m) for meshing.
K = 0.04             # Smooth-union radius (m) inside a group.
MIN_THICK = 0.06     # Thinner parts (straps, trims, props) stay separate.
MAX_METAL = 0.6      # Chrome and mirror parts keep their own shiny material.
JOINT_REACH = 0.18   # A collar only forms if a neighbour is this close (m).
COLLAR = 0.08        # How far past the gap the collar reaches (m).
SIGMA_W = 0.014      # Bone weight falloff (m).
SIGMA_C = 0.006      # Color falloff (m).
TRI_BUDGET = 9000    # Triangles for the whole body.
SHRINK = 0.006       # Body surface sits this far inside the parts (m).


def frame(p):
    B = np.array(p["basis"], dtype=np.float64).reshape(3, 3).T  # columns
    s = np.linalg.norm(B, axis=0)
    return B / np.maximum(s, 1e-9), s, np.array(p["origin"], dtype=np.float64)


def thick(p):
    R, s, _ = frame(p)
    z, k = p["size"], p["kind"]
    if k == "box":
        return min(z[0] * s[0], z[1] * s[1], z[2] * s[2])
    if k == "sphere":
        return 2 * z[0] * min(s)
    if k == "cyl":
        return 2 * max(z[0], z[1]) * min(s[0], s[2])
    if k == "torus":
        return (z[1] - z[0]) * min(s)
    return 0.0


def half_extent(p):
    z, k = p["size"], p["kind"]
    return np.array({"box": [z[0] / 2, z[1] / 2, z[2] / 2], "sphere": [z[0], z[1] / 2, z[0]],
                     "cyl": [max(z[0], z[1]), z[2] / 2, max(z[0], z[1])],
                     "torus": [z[1], (z[1] - z[0]) / 2, z[1]]}[k])


def sdf(p, P):
    R, s, o = frame(p)
    q = (P - o) @ R
    k, z = p["kind"], p["size"]
    if k == "box":
        h = np.array(z) * s * 0.5
        r = min(h.min() * 0.45, 0.04)
        d = np.abs(q) - (h - r)
        return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(axis=1), 0) - r
    if k == "sphere":
        rad = np.array([z[0] * s[0], z[1] * 0.5 * s[1], z[0] * s[2]])
        k0 = np.linalg.norm(q / rad, axis=1)
        k1 = np.linalg.norm(q / (rad * rad), axis=1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    if k == "cyl":
        rt, rb, hgt = z[0], z[1], z[2] * s[1]
        t = np.clip(q[:, 1] / hgt + 0.5, 0, 1)
        rad = (rb + (rt - rb) * t) * 0.5 * (s[0] + s[2])
        dr = np.hypot(q[:, 0], q[:, 2]) - rad
        dy = np.abs(q[:, 1]) - hgt * 0.5
        return np.minimum(np.maximum(dr, dy), 0) + np.hypot(np.maximum(dr, 0), np.maximum(dy, 0))
    if k == "torus":
        ri, ro = z[0] * s[0], z[1] * s[0]
        qq = np.hypot(q[:, 0], q[:, 2]) - (ri + ro) * 0.5
        return np.hypot(qq, q[:, 1] * s[1] / max(s[0], 1e-9)) - (ro - ri) * 0.5
    raise ValueError(k)


def smin(D):
    m = D.min(1)
    return m - K * np.log(np.exp(-(D - m[:, None]) / K).sum(1)) * 0.6


class Group:
    def __init__(self, own, collar, origin, reach):
        self.own, self.collar, self.origin, self.reach = own, collar, origin, reach
        self.members = own + collar

    def field(self, P):
        cols = [sdf(p, P) for p in self.own]
        if self.collar:
            c = np.min(np.stack([sdf(p, P) for p in self.collar], 1), 1)
            cols.append(np.maximum(c, np.linalg.norm(P - self.origin, axis=1) - self.reach))
        return smin(np.stack(cols, 1))

    def bounds(self):
        lo, hi = np.full(3, 1e9), np.full(3, -1e9)
        for p in self.own:
            R, s, o = frame(p)
            e = np.abs(R) @ (half_extent(p) * s) + 0.05
            lo, hi = np.minimum(lo, o - e), np.maximum(hi, o + e)
        if self.collar:
            lo = np.minimum(lo, self.origin - self.reach - 0.03)
            hi = np.maximum(hi, self.origin + self.reach + 0.03)
        return lo, hi


def mesh_group(g):
    lo, hi = g.bounds()
    xs = [np.arange(lo[i], hi[i] + RES, RES) for i in range(3)]
    G = np.stack(np.meshgrid(*xs, indexing="ij"), -1).reshape(-1, 3)
    F = np.empty(len(G), np.float32)
    for a in range(0, len(G), 200000):
        F[a:a + 200000] = g.field(G[a:a + 200000])
    F = F.reshape([len(x) for x in xs])
    if F.min() >= 0:
        return None
    # Slightly inside the parts' own surfaces, so flush trims and glow strips
    # stay visible on top. "ascent" winds faces the way Godot draws them.
    v, f, _, _ = marching_cubes(F, -SHRINK, spacing=(RES, RES, RES), gradient_direction="ascent")
    return v + lo, f


def main():
    src, dst = sys.argv[1], sys.argv[2]
    data = json.load(open(src))
    allp = data["parts"]
    bones = [p for p in allp if p["kind"] in ("box", "sphere", "cyl", "torus")
             and not p["glow"] and p["opaque"] and p.get("metal", 0.0) < MAX_METAL
             and thick(p) >= MIN_THICK]
    for i, p in enumerate(bones):
        p["bone"] = i
    groups = {}
    for p in bones:
        groups.setdefault(p["pivot"], []).append(p)
    built = []
    for piv, own in groups.items():
        others = [p for p in bones if p["pivot"] != piv]
        origin = np.array(own[0]["pivot_origin"])
        collar, reach = [], 0.0
        if piv != "" and others:
            d = np.array([sdf(p, origin[None, :])[0] for p in others])
            if d.min() < JOINT_REACH:
                reach = max(d.min(), 0.0) + COLLAR
                collar = [p for p, dd in zip(others, d) if dd < reach]
        g = Group(own, collar, origin, reach)
        out = mesh_group(g)
        if out is not None:
            built.append((g, out[0], out[1]))
    total = sum(len(f) for _, _, f in built)
    keep = min(1.0, TRI_BUDGET / max(total, 1))
    V, N, C, BI, BW, I = [], [], [], [], [], []
    base = 0
    for g, v, f in built:
        if keep < 1.0 and len(f) > 200:
            v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), 1.0 - keep)
            v = v.astype(np.float64)
        # Normals from the field's gradient: smooth and outward.
        e = 0.003
        n = np.stack([g.field(v + d) - g.field(v - d) for d in np.eye(3) * e], 1)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        D = np.stack([sdf(p, v) for p in g.members], 1)
        dmin = D.min(1, keepdims=True)
        cols = np.array([p["col"] for p in g.members])
        wc = np.exp(-(D - dmin) / SIGMA_C)
        c = (wc @ cols) / wc.sum(1, keepdims=True)
        ww = np.exp(-(D - dmin) / SIGMA_W)
        order = np.argsort(-ww, 1)[:, :4]
        w4 = np.take_along_axis(ww, order, 1)
        w4 /= w4.sum(1, keepdims=True)
        ids = np.array([p["bone"] for p in g.members])[order]
        if ids.shape[1] < 4:
            pad = 4 - ids.shape[1]
            ids = np.pad(ids, ((0, 0), (0, pad)))
            w4 = np.pad(w4, ((0, 0), (0, pad)))
        V.append(v); N.append(n); C.append(c); BI.append(ids); BW.append(w4); I.append(f + base)
        base += len(v)
    V, N, C = np.concatenate(V), np.concatenate(N), np.concatenate(C)
    BI, BW, I = np.concatenate(BI), np.concatenate(BW), np.concatenate(I)
    out = {"id": data["id"], "parts": [p["path"] for p in bones],
           "binds": [p["basis"] + p["origin"] for p in bones],
           "cols": [p["col"] for p in bones],
           "v": V.round(4).ravel().tolist(), "n": N.round(3).ravel().tolist(),
           "c": C.round(3).ravel().tolist(), "bi": BI.astype(int).ravel().tolist(),
           "bw": BW.round(4).ravel().tolist(), "i": I.astype(int).ravel().tolist()}
    json.dump(out, open(dst, "w"))
    print(dst, len(V), "verts", len(I), "tris", len(bones), "bones", len(built), "groups")


if __name__ == "__main__":
    main()
