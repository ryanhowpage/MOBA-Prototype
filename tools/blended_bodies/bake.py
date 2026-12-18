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
JOINT_DRIFT = 0.03   # A joint's pivot may slide this far off its parent (m).
JOINT_TURN = 2.4     # ...and turn this far from rest (rad), or it is a prop.
MAX_STRETCH = 3.0    # An edge may not grow past this many times its rest length...
STRETCH_SLACK = 0.15 # ...and by more than this (m): joint bends stay under it.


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
        return np.hypot(qq, q[:, 1] * s[0] / max(s[1], 1e-9)) - (ro - ri) * 0.5
    raise ValueError(k)


def mat4(a):
    M = np.eye(4)
    M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = a[0:3], a[3:6], a[6:9], a[9:12]
    return M


def poses(p):
    """The part's model-space 4x4 transform in every exported pose."""
    if "_P" not in p:
        p["_P"] = np.array([mat4(a) for a in p.get("poses", [])]).reshape(-1, 4, 4)
        p["_S"] = np.array(p.get("shown", []), dtype=bool)
    return p["_P"], p["_S"]


def rest(p):
    return mat4(p["basis"] + p["origin"])


def parent_pivot(piv, keys):
    """The nearest ancestor pivot that has its own group, or None."""
    parts = piv.split("/") if piv else []
    for n in range(len(parts) - 1, -1, -1):
        cand = "/".join(parts[:n])
        if cand in keys and cand != piv:
            return cand
    return None


def moves_like_joint(own, par, joint):
    """True when the group turns about its pivot like a shoulder or knee in
    every pose: the pivot stays on the parent and the turn stays bounded.
    Spinning props and weapons that swing loose or drop fail this."""
    Po, So = poses(own)
    Pp, Sp = poses(par)
    if len(Po) == 0 or len(Po) != len(Pp):
        return True
    j = np.append(joint, 1.0)
    jo = Po @ (np.linalg.inv(rest(own)) @ j)
    jp = Pp @ (np.linalg.inv(rest(par)) @ j)
    ok = So & Sp
    if not ok.any():
        return True
    if np.linalg.norm(jo[ok, :3] - jp[ok, :3], axis=1).max() > JOINT_DRIFT:
        return False
    rel0 = np.linalg.inv(rest(par)) @ rest(own)
    R0 = rel0[:3, :3] / np.linalg.norm(rel0[:3, :3], axis=0)
    for P1, P2 in zip(Pp[ok], Po[ok]):
        rel = np.linalg.inv(P1) @ P2
        R = rel[:3, :3] / np.linalg.norm(rel[:3, :3], axis=0)
        c = (np.trace(R0.T @ R) - 1.0) / 2.0
        if np.arccos(np.clip(c, -1.0, 1.0)) > JOINT_TURN:
            return False
    return True


def worst_stretch(v, f, ids, w4, members_by_bone):
    """Skins the mesh through every exported pose (as Godot will) and returns
    the worst edge growth: (ratio, meters)."""
    bone_ids = sorted(set(ids.ravel().tolist()))
    if not bone_ids or len(poses(members_by_bone[bone_ids[0]])[0]) == 0:
        return 1.0, 0.0
    n = len(poses(members_by_bone[bone_ids[0]])[0])
    E = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    L0 = np.linalg.norm(v[E[:, 0]] - v[E[:, 1]], axis=1)
    vh = np.c_[v, np.ones(len(v))]
    worst_r, worst_m = 1.0, 0.0
    for s in range(n):
        out = np.zeros((len(v), 3))
        for b in bone_ids:
            p = members_by_bone[b]
            P, S = poses(p)
            Ms = P[s].copy()
            if not S[s]:
                # A hidden part's bone shrinks to nothing (BlendedBody.sync).
                Ms[:3, :3] = Ms[:3, :3] / np.linalg.norm(Ms[:3, :3], axis=0) * 0.001
            M = Ms @ np.linalg.inv(rest(p))
            wb = np.where(ids == b, w4, 0.0).sum(1)
            out += wb[:, None] * (vh @ M.T)[:, :3]
        L = np.linalg.norm(out[E[:, 0]] - out[E[:, 1]], axis=1)
        bad = (L > L0 * MAX_STRETCH) & (L > L0 + STRETCH_SLACK)
        r = (L / np.maximum(L0, 1e-6)).max()
        worst_r = max(worst_r, r if bad.any() else 1.0)
        worst_m = max(worst_m, (L - L0).max() if bad.any() else 0.0)
    return worst_r, worst_m


def weights(g, v):
    """Four bone ids and weights per vertex, falling off with distance."""
    D = np.stack([sdf(p, v) for p in g.members], 1)
    ww = np.exp(-(D - D.min(1, keepdims=True)) / SIGMA_W)
    order = np.argsort(-ww, 1)[:, :4]
    w4 = np.take_along_axis(ww, order, 1)
    w4 /= w4.sum(1, keepdims=True)
    ids = np.array([p["bone"] for p in g.members])[order]
    if ids.shape[1] < 4:
        pad = 4 - ids.shape[1]
        ids = np.pad(ids, ((0, 0), (0, pad)))
        w4 = np.pad(w4, ((0, 0), (0, pad)))
    return ids, w4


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
             and not p.get("random", False)
             and thick(p) >= MIN_THICK]
    for i, p in enumerate(bones):
        p["bone"] = i
    groups = {}
    for p in bones:
        groups.setdefault(p["pivot"], []).append(p)
    by_bone = {p["bone"]: p for p in bones}
    plans = []
    loose = 0
    for piv, own in groups.items():
        origin = np.array(own[0]["pivot_origin"])
        # A collar only grows into the parent group (shoulder into torso,
        # shin into thigh), never into a sibling, and only if the group
        # moves like a joint: spinning props and weapons stay rigid.
        par = parent_pivot(piv, groups.keys()) if piv != "" else None
        others = groups[par] if par is not None else []
        collar, reach = [], 0.0
        if others and moves_like_joint(own[0], others[0], origin):
            d = np.array([sdf(p, origin[None, :])[0] for p in others])
            if d.min() < JOINT_REACH:
                reach = max(d.min(), 0.0) + COLLAR
                collar = [p for p, dd in zip(others, d) if dd < reach]
        plans.append([piv, own, collar, origin, reach])
    # Mesh every group, decimate to the shared budget, then skin each through
    # every pose. A group that stretches loses its collar; one that still
    # stretches sheds the parts that move inside it. Repeat until clean.
    for attempt in range(6):
        built = []
        for plan in plans:
            g = Group(plan[1], plan[2], plan[3], plan[4])
            out = mesh_group(g) if plan[1] else None
            if out is not None:
                built.append((g, out[0], out[1], plan))
        total = sum(len(f) for _, _, f, _ in built)
        keep = min(1.0, TRI_BUDGET / max(total, 1))
        dirty = False
        for i, (g, v, f, plan) in enumerate(built):
            if keep < 1.0 and len(f) > 200:
                v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), 1.0 - keep)
                v = v.astype(np.float64)
            built[i] = (g, v, f, plan)
            ids, w4 = weights(g, v)
            r, m = worst_stretch(v, f, ids, w4, by_bone)
            if r <= 1.0:
                continue
            dirty = True
            piv, own = plan[0], plan[1]
            if plan[2]:
                print("  %s: collar stretches %.1fx (%.2f m) in some pose; meshed without it" % (piv, r, m))
                plan[2], plan[4] = [], 0.0
                continue
            # Parts that move against the rest of their own group (a spinning
            # disc on a fixed mount) leave the body and keep their own mesh.
            S0 = poses(own[0])[1]
            mover = [p for p in own[1:] if not moves_like_joint(p, own[0], np.array(p["origin"]))
                     or not np.array_equal(poses(p)[1], S0)]
            if not mover:
                mover = own[1:] if len(own) > 1 else own
            print("  %s: %d part(s) move inside the group; left separate" % (piv, len(mover)))
            loose += len(mover)
            plan[1] = [p for p in own if p not in mover]
        if not dirty:
            break
    built = [(g, v, f) for g, v, f, _ in built]
    used = [p for g, _, _ in built for p in g.members]
    bones = [p for p in bones if p in used]
    remap = {p["bone"]: i for i, p in enumerate(bones)}
    for p in bones:
        p["bone"] = remap[p["bone"]]
    V, N, C, BI, BW, I = [], [], [], [], [], []
    base = 0
    for g, v, f in built:
        # Normals from the field's gradient: smooth and outward.
        e = 0.003
        n = np.stack([g.field(v + d) - g.field(v - d) for d in np.eye(3) * e], 1)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        D = np.stack([sdf(p, v) for p in g.members], 1)
        dmin = D.min(1, keepdims=True)
        cols = np.array([p["col"] for p in g.members])
        wc = np.exp(-(D - dmin) / SIGMA_C)
        c = (wc @ cols) / wc.sum(1, keepdims=True)
        ids, w4 = weights(g, v)
        V.append(v); N.append(n); C.append(c); BI.append(ids); BW.append(w4); I.append(f + base)
        base += len(v)
    V, N, C = np.concatenate(V), np.concatenate(N), np.concatenate(C)
    BI, BW, I = np.concatenate(BI), np.concatenate(BW), np.concatenate(I)
    r, m = worst_stretch(V, I, BI, BW, {p["bone"]: p for p in bones})
    out = {"id": data["id"], "stretch": [round(float(r), 2), round(float(m), 3)],
           "parts": [p["path"] for p in bones],
           "binds": [p["basis"] + p["origin"] for p in bones],
           "cols": [p["col"] for p in bones],
           "v": V.round(4).ravel().tolist(), "n": N.round(3).ravel().tolist(),
           "c": C.round(3).ravel().tolist(), "bi": BI.astype(int).ravel().tolist(),
           "bw": BW.round(4).ravel().tolist(), "i": I.astype(int).ravel().tolist()}
    json.dump(out, open(dst, "w"))
    print(dst, len(V), "verts", len(I), "tris", len(bones), "bones", len(built), "groups", loose, "loose", "stretch", out["stretch"])


if __name__ == "__main__":
    main()
