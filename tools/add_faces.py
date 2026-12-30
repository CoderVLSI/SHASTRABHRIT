#!/usr/bin/env python3
"""Gives the character models faces that move. Usage: add_faces.py [--check] [model.glb ...]

The models were sculpted as one rigid head. This finds the eyes, brows, lips and beard among the head's separate
pieces, moves them to a small second mesh called "Face" on the same skeleton, adds eyelids, the inside of the mouth,
teeth and tears (all hidden at rest), and writes the blend shapes in SHAPES. scripts/actors/face.gd drives them.
Nothing changes in the resting face. Models already done, and creatures without such a face, are left alone."""
import glob, json, os, struct, sys
import numpy as np
import scipy.sparse as sp, scipy.sparse.csgraph as csg
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHAPES = ["blink", "wide", "squint", "look_side", "look_up", "brow_up", "brow_down", "brow_sad",
          "open", "smile", "frown", "round", "snarl", "tears"]
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(path):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; o = 20 + n
    return json.loads(b[20:o]), bytearray(b[o + 8:o + 8 + struct.unpack("<I", b[o:o + 4])[0]])


def read(j, data, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t = TYPES[a["componentType"]]; w = WIDTH[a["type"]]
    assert "byteStride" not in v and not a.get("normalized")
    return np.frombuffer(bytes(data), t, a["count"] * w, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, w)


def pieces(p, tri):
    """Connected pieces, seams joined."""
    _, w = np.unique(np.round(p, 5), axis=0, return_inverse=True); w = w.ravel(); t = w[tri]
    e = np.vstack([t[:, :2], t[:, 1:]])
    return csg.connected_components(sp.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(w.max() + 1,) * 2), directed=False)[1][w]


class Face:
    """One face: (n,3) arrays in its own frame, in sculpting millimetres. x to the character's left, y up, z out."""
    def __init__(self, lashes, isl, colour, joints):
        self.out = []  # (points, colour, triangles, {shape: delta}, joint)
        right, left = sorted(lashes, key=lambda i: isl[i].mean(0)[0])
        a, b = isl[right].mean(0), isl[left].mean(0)
        self.x = (b - a) / np.linalg.norm(b - a); up = np.array([0, 1., 0]); up -= self.x * up.dot(self.x)
        self.y = up / np.linalg.norm(up); self.z = np.cross(self.x, self.y)
        self.unit = np.linalg.norm(b - a) / 98.0; self.o = (a + b) / 2
        self.joint = joints[left]; self.used = {}
        self.colour = colour; self.isl = isl
        near = [i for i in isl if np.linalg.norm(isl[i].mean(0) - self.o) < 190 * self.unit and joints[i] == self.joint]
        self.p = {i: self.to(isl[i]) for i in near}; self.c = {i: self.p[i].mean(0) for i in near}
        self.eyes = (right, left)

    def to(self, p): return (p - self.o) @ np.stack([self.x, self.y, self.z], 1) / self.unit
    def back(self, d): return d @ np.stack([self.x, self.y, self.z]) * self.unit

    def find(self, count, x, y, tol, k=1):
        got = sorted((np.hypot(self.c[i][0] - x, self.c[i][1] - y), i) for i in self.p if len(self.p[i]) == count and i not in self.used)
        return [i for d, i in got if d < tol][:k]

    def take(self, i, deltas): self.used[i] = deltas

    def surface(self, ids):
        fs = []
        for i in ids:
            q = self.p[i]; q = q[q[:, 2] > (q[:, 2].max() + q[:, 2].min()) / 2 + 2]  # the front half
            fs.append((LinearNDInterpolator(q[:, :2], q[:, 2]), NearestNDInterpolator(q[:, :2], q[:, 2])))
        def f(xy):
            hs = [np.where(np.isnan(h := l(xy)), -1e3, h) for l, _ in fs]
            h = np.max(hs, 0)
            return np.where(h < -900, fs[0][1](xy), h)
        self.f = f

    def slide(self, p, dxy, lift=0.0):
        """Move along the skin."""
        p = np.asarray(p, float); d = np.zeros_like(p); d[:, :2] = dxy
        d[:, 2] = self.f(p[:, :2] + d[:, :2]) - self.f(p[:, :2]) + lift
        return d

    def add(self, pts, colour, tri, deltas):
        self.out.append((np.asarray(pts, float), np.asarray(colour, float), np.asarray(tri), deltas))


def grid(cols, rows):
    a = np.arange(cols * rows).reshape(rows, cols)
    q = np.stack([a[:-1, :-1], a[:-1, 1:], a[1:, 1:], a[1:, :-1]], -1).reshape(-1, 4)
    return np.vstack([q[:, [0, 2, 1]], q[:, [0, 3, 2]]])


def eye(f, lash, skin):
    p = f.p[lash]; s = 1 if f.c[lash][0] > 0 else -1; cx, cy = f.c[lash][:2]
    ring = p.reshape(14, 6, 3); U = ring[:13].mean(1); U = U[np.argsort(U[:, 0] * s)] if (U[0, 0] - U[-1, 0]) * s > 0 else U
    low = f.find(65, cx, cy - 16, 25); white = f.find(63, cx, cy - 8, 14)
    if not low or not white: raise ValueError("eye pieces missing")
    low, white = low[0], white[0]
    L = f.p[low].reshape(13, 5, 3).mean(1)
    t = np.linspace(-1, 1, 13); arc = 1 - t ** 2
    x0, half = (U[0, 0] + U[12, 0]) / 2, (U[12, 0] - U[0, 0]) / 2
    T = lambda q: np.clip((q[:, 0] - x0) / half, -1, 1)
    def at(curve, q): return np.stack([np.interp(T(q), t, curve[:, k]) for k in range(3)], 1)
    gap = L - U
    # Upper lid: folded behind the lash, drawn down over the eye.
    rows = np.linspace(0, 1, 7)
    shut = np.concatenate([U + gap * r + np.outer(7.5 * arc ** .6 * np.sqrt(max(0, 4 * r * (1 - r))) + .6 * r, [0, 0, 1]) for r in rows])
    fold = np.tile(U - [0, 0, 1.0], (7, 1))
    lidcol = np.tile(skin * .82, (91, 1)); tri = grid(13, 7)
    if s < 0: tri = tri[:, ::-1]
    wide = np.outer(5.5 * arc, [0, 1, 0.])
    f.add(fold, lidcol, tri, {"blink": shut - fold, "wide": np.tile(wide, (7, 1)), "normal": shut})
    # Lower lid.
    rise = np.concatenate([L - gap * r * .42 + np.outer(6 * arc * np.sin(np.pi * r * .5), [0, 0, 1]) for r in rows[::-1]])
    fold = np.tile(L - [0, 0, 1.0], (7, 1))
    f.add(fold, lidcol, tri, {"squint": rise - fold, "normal": rise})
    d = np.zeros_like(ring); d[:13] = (gap * .94 + np.outer(1.4 * arc, [0, 0, 1]))[:, None]; d[13] = gap[12] * .5 + [0, -4, 0]
    w = np.zeros_like(ring); w[:13] = wide[:, None]
    f.take(lash, {"blink": d.reshape(-1, 3), "wide": w.reshape(-1, 3)})
    f.take(low, {"squint": np.repeat(-gap * .42 + np.outer(6 * arc, [0, 0, 1]), 5, 0)})
    q = f.p[white]; u, l = at(U, q), at(L, q); h = np.clip((q[:, 1] - l[:, 1]) / np.maximum(u[:, 1] - l[:, 1], .5), 0, 1)
    f.take(white, {"wide": np.outer(5.5 * (1 - T(q) ** 2) * h, [0, 1, 0]), "blink": (l - u) * h[:, None] * .97 - [0, 0, 1.]})
    for n in (86, 62, 62, 34):
        for i in f.find(n, cx - 1 * s, cy - 7, 14):
            q = f.p[i]
            side = f.slide(np.tile(f.c[i], (len(q), 1)), np.tile([8., 0], (len(q), 1))); raise_ = f.slide(np.tile(f.c[i], (len(q), 1)), np.tile([0, 4.5], (len(q), 1)))
            f.take(i, {"look_side": side, "look_up": raise_, "blink": np.tile([0, -2.5, -9.], (len(q), 1))})
    # Brow: inner end first.
    for i in f.find(48, cx + 5 * s, cy + 24, 24):
        q = f.p[i]; k = np.clip((q[:, 0] * s - (q[:, 0] * s).min()) / np.ptp(q[:, 0]), 0, 1)
        mid = 1 - (2 * k - 1) ** 2
        f.take(i, {"brow_up": f.slide(q, np.stack([0 * k, 8 + 3 * mid], 1), .8),
                   "brow_down": f.slide(q, np.stack([-4 * s * (1 - k), -13 * (1 - k) ** 1.2 - 2 * mid + 5 * k], 1), 1.5),
                   "brow_sad": f.slide(q, np.stack([-3 * s * (1 - k), 13 * (1 - k) ** 1.3 - 6 * k], 1), 1.0)})
    # Tears: a run of water from the lower lid down the cheek.
    n = 9; r = np.linspace(0, 1, n); line = np.stack([np.full(n, L[5, 0] - 1 * s) + 3 * s * np.sin(r * 2), L[5, 1] - 1 - 46 * r], 1)
    line = np.column_stack([line, f.f(line)]); size = np.array([1.2, 2, 2, 1.8, 1.8, 1.8, 2.2, 3.4, .4])
    ang = np.linspace(0, 2 * np.pi, 7)[:-1]
    tube = (line[:, None] + np.stack([np.outer(size, np.cos(ang)), np.outer(size * 1.2, 0 * ang + 0), np.outer(size, np.sin(ang)) + 1], -1))
    hide = np.repeat(line - [0, 0, 6], 6, 0); idx = np.arange(n * 6).reshape(n, 6); nxt = np.roll(idx, -1, 1)
    tri = np.vstack([np.stack([idx[:-1], nxt[:-1], nxt[1:]], -1).reshape(-1, 3), np.stack([idx[:-1], nxt[1:], idx[1:]], -1).reshape(-1, 3)])[:, ::-1]
    f.add(hide, np.tile([.62, .82, 1.], (n * 6, 1)), tri, {"tears": tube.reshape(-1, 3) - hide, "normal": tube.reshape(-1, 3)})


def mouth(f, skin):
    y0 = min(f.c[i][1] for i in f.eyes) - 85
    upper = f.find(49, 0, y0, 32); lower = f.find(35, 0, y0, 32); line = f.find(30, 0, y0, 32); muzzle = f.find(66, 0, y0, 40)
    if not (upper and lower and line) and not muzzle: return False
    ln = (line or muzzle)[0]; sides = 6; mid = f.p[ln].reshape(-1, sides, 3).mean(1)
    if mid[0, 0] > mid[-1, 0]: mid = mid[::-1]
    hw = np.ptp(mid[:, 0]) / 2; ape = not line; big = 1.35 if ape else 1.0
    c = lambda q: np.clip(q[:, 0] / hw, -1.25, 1.25)
    col = lambda *a: np.stack(a, 1)
    def move(q, k):
        """Deltas for lip points; k 1 on the upper lip, -1 on the lower."""
        x = c(q); arc = np.clip(1 - x ** 2, 0, 1); ax = np.abs(x); up = k > 0; z = 0 * x
        return {"open": f.slide(q, col(-2.5 * x, (2.5 if up else -17 * big) * arc ** .75), 0),
                "smile": f.slide(q, col(8 * x * ax, 11 * ax ** 2.2 - 2.5 * arc + (0 if up else -2.5 * arc)), .6),
                "frown": f.slide(q, col(-1.5 * x, -11 * ax ** 2 + 3 * arc), .6),
                "round": f.slide(q, col(-14 * x, (3 if up else -8) * arc), 0) + np.outer(5 * arc, [0, 0, 1]),
                "snarl": f.slide(q, col(3 * x, (6 if up else -6 * big) * arc ** .5 - 3 * ax ** 2), .8)}
    for i in upper + [ln]: f.take(i, move(f.p[i], 1))
    for i in lower: f.take(i, move(f.p[i], -1))
    n = 13; xs = np.linspace(mid[0, 0], mid[-1, 0], n)
    seam = np.stack([np.interp(xs, mid[:, 0], mid[:, k]) for k in range(3)], 1)
    top, bot = move(seam, 1), move(seam, -1); rows = np.linspace(0, 1, 6)
    hidden = seam - [0, 0, 2.2]
    sheet = {}
    def spread(k, part, shares, lift):
        """Rows between the lips, bulging with the skin beneath them."""
        got = []
        for r in shares:
            d = (top[k] * (1 - r) + bot[k] * r)[part]; q = (seam[part] + d)[:, :2]
            d[:, 2] = np.maximum(d[:, 2], f.f(q) + lift - hidden[part][:, 2] - (2.2 if r in (0, 1) else 0)); got.append(d)
        return np.concatenate(got)
    for s in top: sheet[s] = spread(s, slice(None), rows, 2.6 if ape else 1.6)
    base = np.tile(hidden, (6, 1)); shade = np.concatenate([np.tile(np.array([.10, .008, .012]) + np.array([.24, .03, .035]) * r ** 3, (n, 1)) for r in rows])
    f.add(base, shade, grid(n, 6), {**sheet, "normal": base + sheet["open"]})
    inner = slice(1, n - 1); bite = {s: spread(s, inner, (0, .2, .38), 3.4 if ape else 2.4) for s in top}
    tb = np.tile(hidden[inner] + [0, 0, .7], (3, 1))
    f.add(tb, np.tile([.92, .84, .70], (len(tb), 1)), grid(n - 2, 3), {**bite, "normal": tb + bite["open"]})
    if ape:  # these have no lower lip of their own
        ang = np.linspace(0, 2 * np.pi, 7)[:-1]; size = 4.2 * np.clip(1 - (xs / hw) ** 2, .1, 1) ** .4
        tube = (seam[:, None] + np.stack([0 * np.outer(size, ang), np.outer(size, np.cos(ang)), np.outer(size, np.sin(ang)) + 0], -1))
        hide = tube - [0, 0, 6.0]; idx = np.arange(n * 6).reshape(n, 6); nxt = np.roll(idx, -1, 1)
        tri = np.vstack([np.stack([idx[:-1], nxt[:-1], nxt[1:]], -1).reshape(-1, 3), np.stack([idx[:-1], nxt[1:], idx[1:]], -1).reshape(-1, 3)])
        f.add(hide.reshape(-1, 3), np.tile(skin * .5, (n * 6, 1)), tri, {**{s: np.repeat(bot[s], 6, 0) + [0, 0, 6.5] for s in bot}, "normal": tube.reshape(-1, 3)})
    # The chin's hair goes with the jaw; a moustache follows the smile.
    my = seam[:, 1].mean()
    for i in list(f.p):
        if i in f.used: continue
        q, m = f.p[i], f.c[i]; hair = len(q) in (36, 40, 35, 24)
        if hair and m[1] < my - 22 and abs(m[0]) < 80 and m[2] > -75 and q[:, 1].max() < my + 60 and np.ptp(q[:, 1]) > 40:
            w = np.clip(1.1 - np.abs(q[:, 0]) / 95, 0, 1) * np.clip((my + 25 - q[:, 1]) / 30, 0, 1)
            f.take(i, {"open": np.outer(w, [0, -13. * big, -2]), "round": np.outer(w, [0, -5., 1]), "snarl": np.outer(w, [0, -4., 0])})
        elif len(q) == 54 and abs(m[1] - my) < 30 and abs(m[0]) < 70 and np.ptp(q[:, 0]) > 50:
            x = np.clip(np.abs(q[:, 0]) / hw, 0, 1.6); sg = np.sign(m[0])
            f.take(i, {"smile": np.outer(7 * x ** 1.5, [.5 * sg, 1, 0]), "frown": np.outer(5 * x, [0, -1, 0]),
                       "snarl": np.outer(4 * np.clip(1.4 - x, 0, 1), [0, 1, .3]), "open": np.outer(1.5 * np.clip(1.4 - x, 0, 1), [0, 1, 0])})
    return True


def normals(p, tri):
    n = np.zeros_like(p); w = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    for k in range(3): np.add.at(n, tri[:, k], w)
    l = np.linalg.norm(n, axis=1, keepdims=True); return np.where(l > 1e-12, n / np.maximum(l, 1e-12), [0, 0, 1.])


def convert(path, check=False):
    name = os.path.basename(path)[:-4]; j, data = load(path)
    if any(n.get("name") == "Face" for n in j["nodes"]): return name + ": already done"
    pr = j["meshes"][0]["primitives"][0]; A = pr["attributes"]; ids = j["accessors"][pr["indices"]]
    P, N, C, J, W = (read(j, data, A[k]) for k in ("POSITION", "NORMAL", "COLOR_0", "JOINTS_0", "WEIGHTS_0"))
    tri = read(j, data, pr["indices"]).reshape(-1, 3).astype(int); lab = pieces(P, tri)
    bones = [j["nodes"][i]["name"] for i in j["skins"][0]["joints"]]
    main = J[np.arange(len(J)), W.argmax(1)]; rigid = W.max(1) > .99
    groups = {}
    order = np.argsort(lab, kind="stable"); cuts = np.flatnonzero(np.diff(lab[order])) + 1
    for g in np.split(order, cuts):
        if len(g) <= 448 and rigid[g].all() and "Head" in bones[main[g[0]]]: groups[lab[g[0]]] = np.sort(g)
    isl = {i: P[g].astype(float) for i, g in groups.items()}; joints = {i: main[g[0]] for i, g in groups.items()}
    colour = {i: C[g].astype(float) for i, g in groups.items()}
    lash = [i for i in isl if len(isl[i]) == 84 and colour[i].max() < .05]
    if not lash or len(lash) % 2: return f"{name}: no eyes found ({len(lash)}), left alone"
    # Pair the eyes: nearest first (a many-headed one has several faces).
    pairs = []; left = set(lash)
    while left:
        a, b = min(((a, b) for a in left for b in left if a < b), key=lambda ab: np.linalg.norm(isl[ab[0]].mean(0) - isl[ab[1]].mean(0)))
        pairs.append((a, b)); left -= {a, b}
    parts = []; gone = set(); talk = 0
    for pair in pairs:
        f = Face(pair, isl, colour, joints)
        heads = sorted((np.linalg.norm(f.c[i] - [0, -10, -90]), i) for i in f.p if len(f.p[i]) == 448)
        skin = colour[heads[0][1]].mean(0)
        f.surface([heads[0][1]] + [i for n in (222, 162) for i in f.find(n, 0, -70, 45)])
        for l in f.eyes: eye(f, l, skin)
        talk += mouth(f, skin)
        assert not gone & set(f.used), "two faces claim one piece"
        gone |= set(f.used)
        for i, d in f.used.items():
            g = groups[i]; back = {v: k for k, v in enumerate(g)}
            t = np.array([[back[v] for v in x] for x in tri[lab[tri[:, 0]] == i]])
            parts.append((P[g], N[g], C[g], f.joint, t, {s: f.back(v) for s, v in d.items()}))
        for pts, col, t, d, in f.out:
            where = lambda q: f.back(q) + f.o
            shape = d.pop("normal");
            parts.append((where(pts), normals(where(shape), t), col, f.joint, t, {s: f.back(v) for s, v in d.items()}))
    count = sum(len(p[0]) for p in parts)
    report = f"{name}: {len(pairs)} face(s), {talk} mouth(s), {count} vertices"
    if check: return report
    def push(arr, typ, comp, bounds=False):
        arr = np.ascontiguousarray(arr, dtype=TYPES[comp])
        while len(data) % 4: data.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": arr.nbytes}); data.extend(arr.tobytes())
        a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": comp, "count": len(arr), "type": typ}
        if bounds: a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
        j["accessors"].append(a); return len(j["accessors"]) - 1
    # The shorter index list goes where the old one stood.
    keep = tri[~np.isin(lab[tri[:, 0]], list(gone))].ravel().astype(TYPES[ids["componentType"]]).tobytes()
    view = j["bufferViews"][ids["bufferView"]]; o = view.get("byteOffset", 0) + ids.get("byteOffset", 0)
    data[o:o + len(keep)] = keep; ids["count"] = len(keep) // np.dtype(TYPES[ids["componentType"]]).itemsize; view["byteLength"] = len(keep)
    offs = np.cumsum([0] + [len(p[0]) for p in parts]); joint = np.zeros((count, 4), int); joint[:, 0] = np.concatenate([[p[3]] * len(p[0]) for p in parts])
    prim = {"attributes": {"POSITION": push(np.vstack([p[0] for p in parts]), "VEC3", 5126, True), "NORMAL": push(np.vstack([p[1] for p in parts]), "VEC3", 5126),
            "COLOR_0": push(np.vstack([p[2] for p in parts]), "VEC3", 5126), "JOINTS_0": push(joint, "VEC4", 5121),
            "WEIGHTS_0": push(np.tile([1., 0, 0, 0], (count, 1)), "VEC4", 5126)},
            "indices": push(np.vstack([p[4] + o for p, o in zip(parts, offs)]).reshape(-1, 1), "SCALAR", 5123 if count < 65535 else 5125),
            "material": pr["material"], "targets": []}
    for s in SHAPES:
        d = np.vstack([p[5].get(s, np.zeros((len(p[0]), 3))) for p in parts]); assert np.isfinite(d).all(), s
        # Sparse: most of a face does not move in any one shape.
        hit = np.flatnonzero(np.abs(d).max(1) > 1e-6)
        if len(hit) == 0: hit = np.array([0])
        a, b = push(hit.reshape(-1, 1), "SCALAR", 5123 if count < 65535 else 5125), push(d[hit], "VEC3", 5126)
        j["accessors"].pop(b); ra = j["accessors"].pop(a)
        j["accessors"].append({"componentType": 5126, "count": count, "type": "VEC3", "min": d.min(0).tolist(), "max": d.max(0).tolist(),
                               "sparse": {"count": len(hit), "indices": {"bufferView": ra["bufferView"], "componentType": ra["componentType"]},
                                          "values": {"bufferView": ra["bufferView"] + 1}}})
        prim["targets"].append({"POSITION": len(j["accessors"]) - 1})
    j["meshes"].append({"name": "Face", "primitives": [prim], "weights": [0.0] * len(SHAPES), "extras": {"targetNames": SHAPES}})
    body = next(i for i, n in enumerate(j["nodes"]) if n.get("mesh") == 0)
    j["nodes"].append({"name": "Face", "mesh": len(j["meshes"]) - 1, "skin": j["nodes"][body]["skin"]})
    next(s for s in j["scenes"] if body in s["nodes"])["nodes"].append(len(j["nodes"]) - 1)
    while len(data) % 4: data.append(0)
    j["buffers"][0]["byteLength"] = len(data); head = json.dumps(j, separators=(",", ":")).encode(); head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(data)) + struct.pack("<II", len(head), 0x4E4F534A) + head + struct.pack("<II", len(data), 0x004E4942) + data)
    return report


def attempt(a):
    try: return convert(*a)
    except Exception as e: return f"{os.path.basename(a[0])}: FAILED {type(e).__name__}: {e}"


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    args = [a for a in sys.argv[1:] if a != "--check"] or sorted(glob.glob(ROOT + "/assets/characters/*.glb"))
    with ProcessPoolExecutor() as pool:
        got = list(pool.map(attempt, [(a, "--check" in sys.argv) for a in args]))
    print("\n".join(got)); sys.exit(any("FAILED" in g for g in got))
