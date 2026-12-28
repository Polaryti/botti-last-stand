"""Sculpts a creature as bodies are made: bones, muscle over them, hide over that. Everything soft is a field (tapered
capsules and ellipsoids that melt into one another, with cuts taken out), turned into one skin; everything hard (iron, teeth,
claws, straps) is faces, tied to a bone. Colours, shade and the pull of each bone on each point are worked out here once,
and tools/beasts/bake_beasts.gd makes the game's meshes of them (assets/beasts). Units are metres; it faces +Z, +X its left."""
import json, os
import numpy as np
from skimage import measure
import fast_simplification

FUR, IRON, SKIN, GLOW = 0, 1, 2, 3


def V(*a): return np.array(a, float)


def unit(v):
    v = np.asarray(v, float); return v / max(1e-9, np.linalg.norm(v))


def rot(axis, deg):
    a = unit(axis); t = np.radians(deg); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K


def euler(x=0, y=0, z=0): return rot((0, 1, 0), y) @ rot((1, 0, 0), x) @ rot((0, 0, 1), z)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


_rng = np.random.default_rng(7)
_lat = _rng.random((32, 32, 32))


def noise(p, f):
    """Value noise, 0..1, at points p (n,3), f to a metre."""
    q = p * f + 100.0; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); out = 0
    for c in range(8):
        o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1]); w = np.prod(np.where(o, t, 1 - t), axis=1)
        j = (i + o) % 32; out = out + w * _lat[j[:, 0], j[:, 1], j[:, 2]]
    return out


class Prim:
    def __init__(s, bone, a, b, ra, rb, col, squash=None, turn=None, mat=FUR, pull=1.0):
        s.bone, s.a, s.b, s.ra, s.rb, s.col, s.mat, s.pull = bone, np.asarray(a, float), np.asarray(b, float), ra, rb, np.asarray(col, float), mat, pull
        s.M = None
        if squash is not None: # an ellipsoid or a flattened limb: measured in a space where it is round
            s.M = np.diag(1.0 / np.asarray(squash, float)) @ (np.eye(3) if turn is None else turn.T)
            s.small = min(squash)

    def d(s, p):
        a, b = s.a, s.b; q = p - a; ab = b - a
        if s.M is not None: q = q @ s.M.T; ab = s.M @ ab
        L = ab @ ab; t = np.clip(q @ ab / L, 0, 1) if L > 1e-9 else np.zeros(len(p))
        r = s.ra + (s.rb - s.ra) * t
        out = np.sqrt(((q - t[:, None] * ab) ** 2).sum(1)) - r
        return out * s.small if s.M is not None else out


class Part:
    """One skin: its own fineness, its own number of faces."""
    def __init__(s, beast, name, voxel, faces, k):
        s.beast, s.name, s.voxel, s.faces, s.k, s.prims, s.cuts, s.rough = beast, name, voxel, faces, k, [], [], 0.0

    def cap(s, bone, a, b, ra, rb, col, **kw): s.prims.append(Prim(bone, a, b, ra, rb, col, **kw)); return s

    def ell(s, bone, c, r, col, turn=None, **kw): s.prims.append(Prim(bone, c, c, 1.0, 1.0, col, squash=r, turn=turn, **kw)); return s

    def cut(s, a, b, ra, rb, col=None, squash=None, turn=None): s.cuts.append(Prim("", a, b, ra, rb, (0, 0, 0) if col is None else col, squash=squash, turn=turn)); return s

    def field(s, p, full=False):
        D = np.stack([q.d(p) for q in s.prims]); k = s.k
        lo = D.min(0); d = lo - k * np.log(np.exp(-(D - lo) / k).sum(0)) + k * 0.35
        for c in s.cuts:
            e = -c.d(p); h = np.clip(0.5 + 0.5 * (e - d) / (k * 0.7), 0, 1); d = d + (e - d) * h + k * 0.7 * h * (1 - h)
        return (d, D) if full else d

    def solve(s):
        lo = np.min([np.minimum(q.a, q.b) - max(q.ra, q.rb) * (1.0 if q.M is None else 1.0 / min(1e9, np.min(np.abs(1.0 / np.diag(np.linalg.inv(q.M))))) if False else (1.0 if q.M is None else max(np.linalg.norm(np.linalg.inv(q.M), axis=1)))) for q in s.prims], 0) - 0.08 - s.k
        hi = np.max([np.maximum(q.a, q.b) + max(q.ra, q.rb) * (1.0 if q.M is None else max(np.linalg.norm(np.linalg.inv(q.M), axis=1))) for q in s.prims], 0) + 0.08 + s.k
        n = np.ceil((hi - lo) / s.voxel).astype(int) + 1
        ax = [lo[i] + np.arange(n[i]) * s.voxel for i in range(3)]
        G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
        F = np.concatenate([s.field(g) for g in np.array_split(G, max(1, len(G) // 200000))])
        if s.rough:
            near = np.abs(F) < s.voxel * 4
            F[near] += (noise(G[near] * V(1, 0.35, 1), 26) - 0.5) * s.rough
        v, f, _, _ = measure.marching_cubes(F.reshape(n), 0.0, spacing=(s.voxel,) * 3)
        v = v + lo; f = f[:, ::-1]
        if len(f) > s.faces: v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), 1 - s.faces / len(f), agg=3)
        v = np.asarray(v, float); f = np.asarray(f, int)
        a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
        if (np.einsum("ij,ij->i", a, np.cross(b, c)).sum()) < 0: f = f[:, ::-1]
        return v, f

    def grad(s, v, e=0.006):
        g = np.stack([s.field(v + e * np.eye(3)[i]) - s.field(v - e * np.eye(3)[i]) for i in range(3)], -1)
        return g / np.maximum(1e-9, np.linalg.norm(g, axis=1, keepdims=True))


class Beast:
    def __init__(s, name):
        s.name, s.bones, s.at, s.parent, s.parts, s.hard, s.meta, s.paints = name, [], {}, {}, [], [], {}, []

    # --- bones
    def bone(s, name, parent, at):
        s.bones.append(name); s.at[name] = V(*at); s.parent[name] = parent; return s.at[name]

    def part(s, name, voxel, faces, k=0.03, rough=0.0):
        p = Part(s, name, voxel, faces, k); p.rough = rough; s.parts.append(p); return p

    def paint(s, fn): s.paints.append(fn) # fn(points, normals, colours, material) -> colours

    # --- hard things
    def faces(s, bone, tris, col, mat=IRON, wear=0.16, smooth_=False):
        s.hard.append((bone, np.asarray(tris, float), np.asarray(col, float), mat, wear, smooth_))

    def box(s, bone, c, size, col, turn=None, mat=IRON, taper=1.0, wear=0.16):
        h = np.asarray(size, float) / 2; T = np.eye(3) if turn is None else turn; P = []
        for y in (-1, 1):
            for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)): P.append(V(x * h[0] * (taper if y > 0 else 1), y * h[1], z * h[2] * (taper if y > 0 else 1)))
        P = np.array(P) @ T.T + np.asarray(c, float); q = [(0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)]
        s.faces(bone, [[P[a], P[b], P[c2]] for f in q for a, b, c2 in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))], col, mat, wear)

    def tube(s, bone, pts, radii, col, sides=6, mat=IRON, wear=0.16, flat=None, cap=True, smooth_=False):
        """Through points, as thick as `radii` says at each; `flat`: (way, how flat)."""
        pts = [np.asarray(p, float) for p in pts]; rings = []; ref = None
        for i, p in enumerate(pts):
            t = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
            if ref is None: ref = V(0, 1, 0) if abs(t[1]) < 0.9 else V(0, 0, 1)
            if flat is not None and i == 0: ref = np.asarray(flat[0], float)
            u = unit(ref - t * (ref @ t)); w = np.cross(t, u); ref = u; f = 1.0 if flat is None else flat[1]
            rings.append([p + radii[i] * (np.cos(a) * u * f + np.sin(a) * w) for a in np.arange(sides) * 2 * np.pi / sides])
        T = []
        for i in range(len(pts) - 1):
            for j in range(sides):
                a, b, c, d = rings[i][j], rings[i][(j + 1) % sides], rings[i + 1][(j + 1) % sides], rings[i + 1][j]
                if radii[i] > 1e-4: T.append([a, b, c])
                if radii[i + 1] > 1e-4: T.append([a, c, d])
        if cap:
            for ring, r, p, sgn in ((rings[0], radii[0], pts[0], 1), (rings[-1], radii[-1], pts[-1], -1)):
                if r > 1e-3:
                    for j in range(sides): T.append([p, ring[(j + 1) % sides], ring[j]][::sgn])
        T = np.array(T); mid = T.mean(1) # every face to the outside
        P = np.array(pts); near = P[np.argmin(((mid[:, None] - P[None]) ** 2).sum(-1), 1)]
        seg = np.array([unit(P[min(i + 1, len(P) - 1)] - P[max(0, i - 1)]) for i in np.argmin(((mid[:, None] - P[None]) ** 2).sum(-1), 1)])
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); out = mid - near; along = (out * seg).sum(1, keepdims=True) * seg
        side = np.abs((n * seg).sum(1)) < 0.9 * np.linalg.norm(n, axis=1)
        flip = np.where(side, (n * (out - along)).sum(1) < 0, (n * out).sum(1) < 0); T[flip] = T[flip][:, ::-1]
        s.faces(bone, T, col, mat, wear, smooth_)

    def spike(s, bone, a, b, r, col, sides=5, bend=None, mat=SKIN, wear=0.1):
        a, b = np.asarray(a, float), np.asarray(b, float); m = (a + b) / 2 + (0 if bend is None else np.asarray(bend, float))
        s.tube(bone, [a, a * .3 + m * .7, m * .4 + b * .6, b], [r, r * .82, r * .45, 0.0], col, sides, mat, wear)

    def tufts(s, bone, pts, way, long, col, r=0.03, n=8, spread=0.25, seed=1, bone2=None, droop=0.0):
        """Locks of fur along a line, each a little its own way."""
        g = np.random.default_rng(seed); pts = np.asarray(pts, float); L = np.linspace(0, len(pts) - 1, n)
        for i, x in enumerate(L):
            k = min(int(x), len(pts) - 2); p = pts[k] + (pts[k + 1] - pts[k]) * (x - k); d = unit(np.asarray(way, float) + g.normal(0, spread, 3))
            l = long * g.uniform(0.7, 1.25); e = p + d * l + V(0, -droop * l, 0)
            s.tube(bone if bone2 is None or x < (len(pts) - 1) / 2 else bone2, [p - d * l * .2, p + d * l * .45, e], [r, r * .7, 0], np.asarray(col) * g.uniform(0.7, 1.2), 4, FUR, 0.1)

    # --- done
    def bake(s, folder):
        idx = {b: i for i, b in enumerate(s.bones)}; P, N, C, B, W, M, G = [], [], [], [], [], [], []
        solid = [q for p in s.parts for q in p.prims]
        for part in s.parts:
            v, f = part.solve(); n = part.grad(v); d, D = part.field(v, True)
            w = np.exp(-(D - D.min(0)) / (part.k * 0.9)); cw = w / w.sum(0)
            col = np.stack([q.col for q in part.prims]).T @ cw; mat = np.array([q.mat for q in part.prims], float) @ cw
            # Shade: how shut in each point is, by its own skin and by the rest of the body.
            ao = np.ones(len(v))
            for h in (0.03, 0.08, 0.17): ao *= 0.45 + 0.55 * np.clip(part.field(v + n * h) / h, 0, 1)
            other = [q for q in solid if q not in part.prims]
            if other:
                for h in (0.07, 0.16): ao *= 0.6 + 0.4 * np.clip(np.min([q.d(v + n * h) for q in other], 0) / h, 0, 1)
            C0 = col.T
            for c in part.cuts: # the inside of a mouth, the hollow of an eye
                C0 = C0 + (c.col - C0) * smooth(0.012, -0.004, c.d(v))[:, None]
            for fn in s.paints: C0 = fn(v, n, C0, part.name)
            C0 = C0 * (0.86 + 0.28 * noise(v, 11))[:, None] * (0.42 + 0.58 * ao)[:, None] * (0.8 + 0.2 * smooth(-0.8, 0.5, n[:, 1]))[:, None]
            # Whose it is: the nearest limbs' bones, softly.
            pull = {}
            soft = np.exp(-(D - D.min(0)) / (part.k * 1.6))
            for q, row in zip(part.prims, soft):
                for bone, share in ((q.bone,) if isinstance(q.bone, str) else q.bone) if False else (((q.bone, 1.0),) if isinstance(q.bone, str) else _along(q, v)):
                    pull[bone] = np.maximum(pull.get(bone, 0), row * share * q.pull)
            names = list(pull); w = np.stack([pull[b] for b in names]); top = np.argsort(-w, 0)[:4]
            if len(names) < 4: top = np.vstack([top, np.zeros((4 - len(names), len(v)), int)])
            ww = np.take_along_axis(w, top, 0)
            if len(names) < 4: ww[len(names):] = 0
            ww = ww / ww.sum(0); bb = np.array([idx[b] for b in names])[top]
            face = f.reshape(-1)
            P.append(v[face]); N.append(n[face]); C.append(C0[face]); B.append(bb.T[face]); W.append(ww.T[face]); M.append(np.clip(mat, 0, 2)[face]); G.append(np.zeros(len(face), int))
        g = np.random.default_rng(3)
        for bone, T, col, mat, wear, sm in s.hard:
            n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); n /= np.maximum(1e-9, np.linalg.norm(n, axis=1, keepdims=True)); p = T.reshape(-1, 3); nn = np.repeat(n, 3, 0)
            c = np.repeat((col[None] * (1 + g.uniform(-wear, wear, (len(T), 1)))), 3, 0) * (1 - wear * 1.2 + 2.4 * wear * noise(p, 9))[:, None]
            if mat != GLOW:
                c = c * (0.72 + 0.28 * smooth(-0.9, 0.6, nn[:, 1]))[:, None]
            if sm:
                key = np.round(p, 4); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.reshape(-1); acc = np.zeros((inv.max() + 1, 3)); np.add.at(acc, inv, nn); nn = acc[inv]; nn /= np.maximum(1e-9, np.linalg.norm(nn, axis=1, keepdims=True))
            P.append(p); N.append(nn); C.append(c); b4 = np.zeros((len(p), 4), int); b4[:, 0] = idx[bone]; B.append(b4); w4 = np.zeros((len(p), 4)); w4[:, 0] = 1; W.append(w4); M.append(np.full(len(p), min(mat, 2), float)); G.append(np.full(len(p), 1 if mat == GLOW else 0))
        P, N, C, B, W, M, G = (np.concatenate(x) for x in (P, N, C, B, W, M, G))
        os.makedirs(folder, exist_ok=True); info = {"name": s.name, "bones": s.bones, "parents": [idx.get(s.parent[b], -1) for b in s.bones], "at": [list(map(float, s.at[b])) for b in s.bones], "meta": s.meta, "surfaces": []}
        with open(os.path.join(folder, s.name + ".bin"), "wb") as fh:
            for surf in (0, 1):
                m = G == surf
                if not m.any(): continue
                # Each corner once.
                key = np.concatenate([np.round(P[m], 4), np.round(N[m], 2), np.round(C[m], 3), np.round(M[m], 1)[:, None], B[m][:, :2]], 1)
                _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
                info["surfaces"].append({"glow": bool(surf), "verts": len(first), "tris": len(inv) // 3})
                for a, t in ((P[m][first], "<f4"), (N[m][first], "<f4"), (np.clip(C[m][first], 0, 1), "<f4"), (M[m][first], "<f4"), (B[m][first], "<i4"), (W[m][first], "<f4"), (inv, "<i4")): fh.write(np.ascontiguousarray(a).astype(t).tobytes())
        json.dump(info, open(os.path.join(folder, s.name + ".json"), "w"))
        print(s.name, "bones", len(s.bones), info["surfaces"])


def _along(q, v):
    """A limb that spans two bones: (first, second) by how far along it a point is."""
    ab = q.b - q.a; t = np.clip((v - q.a) @ ab / max(1e-9, ab @ ab), 0, 1); h = smooth(0.25, 0.75, t); return ((q.bone[0], 1 - h), (q.bone[1], h))
