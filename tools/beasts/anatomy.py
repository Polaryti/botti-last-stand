"""What the beasts have in common: where bones are, how muscle lies on them, and the parts of a head."""
import numpy as np
from sculpt import V, unit, rot, euler, noise, smooth, Beast, FUR, IRON, SKIN, GLOW

IRON_C, IRON_PALE, COAL, RUST, BRASS, LEATHER, BONE, OLD_BONE, CLAW, GUM, TONGUE, STEEL = (V(*c) for c in (
    (0.115, 0.112, 0.12), (0.26, 0.25, 0.255), (0.035, 0.032, 0.035), (0.27, 0.12, 0.06), (0.5, 0.33, 0.12), (0.15, 0.08, 0.045), (0.78, 0.7, 0.52), (0.55, 0.46, 0.3),
    (0.09, 0.075, 0.065), (0.2, 0.045, 0.045), (0.42, 0.1, 0.09), (0.42, 0.42, 0.44)))
CLOTH = V(0.36, 0.045, 0.035)
FIRE, FIRE_HOT, EYE = V(1.0, 0.36, 0.07), V(1.0, 0.72, 0.3), V(1.0, 0.62, 0.12)


def side(s, p): return V(p[0] * s, p[1], p[2])


def skeleton(b, J):
    """J: the places of the joints on its left (+X) side; the other side mirrors it."""
    b.bone("root", "", (0, 0, 0)); b.bone("hips", "root", J["hips"]); b.bone("spine", "hips", J["spine"]); b.bone("chest", "spine", J["chest"])
    b.bone("neck", "chest", J["neck"]); b.bone("head", "neck", J["head"]); b.bone("jaw", "head", J["jaw"])
    for s, n in ((1, "l"), (-1, "r")):
        for k, up in (("clav", "chest"), ("arm", "clav"), ("fore", "arm"), ("hand", "fore")): b.bone(k + "_" + n, up + "_" + n if up != "chest" else up, side(s, J[k]))
        for k, up in (("thigh", "hips"), ("shin", "thigh"), ("foot", "shin"), ("toe", "foot")): b.bone(k + "_" + n, up + "_" + n if up != "hips" else up, side(s, J[k]))
        if "ear" in J: b.bone("ear_" + n, "head", side(s, J["ear"]))
    if "tail" in J:
        up = "hips"
        for i, p in enumerate(J["tail"][:-1]): b.bone("tail%d" % i, up, p); up = "tail%d" % i
    b.meta["marks"] = {}


def limbs(p, J, g, col, under, dark, hand_skin=None, foot=True, arms=("l", "r")):
    """Muscle and bone of arms and legs. g: girths."""
    hs = dark if hand_skin is None else hand_skin
    for s, n in ((1, "l"), (-1, "r")):
        A, F, H, C = (side(s, J[k]) for k in ("arm", "fore", "hand", "clav"))
        if n in arms:
            fw = unit(H - F); up = unit(F - A)
            p.ell("arm_" + n, A + V(s * g["delt"] * .12, g["delt"] * .05, 0), V(g["delt"] * .85, g["delt"], g["delt"] * .95), col, pull=0.8)
            p.cap("arm_" + n, A, F, g["arm"], g["elbow"], col)
            p.cap("arm_" + n, A + up * .1 + V(0, 0, g["arm"] * .45), A + up * (np.linalg.norm(F - A) * .72) + V(0, 0, g["arm"] * .5), g["arm"] * .62, g["arm"] * .5, col) # biceps
            p.cap("arm_" + n, A + up * .06 - V(0, 0, g["arm"] * .5), F - V(0, 0, g["elbow"] * .4) - up * .03, g["arm"] * .66, g["elbow"] * .7, dark * .5 + col * .5) # triceps
            p.cap("fore_" + n, F, H, g["elbow"] * .95, g["wrist"], col * .6 + dark * .4)
            p.cap("fore_" + n, F + fw * .04 + V(s * g["elbow"] * .3, 0, 0), F + fw * np.linalg.norm(H - F) * .5 + V(s * g["elbow"] * .2, 0, 0), g["fore"], g["fore"] * .7, col * .6 + dark * .4)
        T, S, K, O = (side(s, J[k]) for k in ("thigh", "shin", "foot", "toe"))
        p.cap("thigh_" + n, T + V(s * .01, 0, 0), S, g["thigh"], g["knee"] * 1.05, col)
        m = T * .6 + S * .4
        p.ell("thigh_" + n, m + V(s * g["thigh"] * .1, 0, -g["thigh"] * .35), V(g["thigh"] * .82, np.linalg.norm(T - S) * .52, g["thigh"] * 1.0), col, turn=_frame(T - S))
        p.cap("shin_" + n, S, K, g["knee"], g["hock"], col * .7 + dark * .3)
        d = K - S; p.ell("shin_" + n, S + d * .3 + V(0, 0, -g["calf"] * .55), V(g["calf"] * .8, np.linalg.norm(d) * .36, g["calf"]), col * .7 + dark * .3, turn=_frame(-d))
        p.cap("foot_" + n, K, O + V(0, g["foot"] * .5, -.02), g["hock"] * .92, g["foot"], dark)
        if foot:
            L = g["paw"]
            for i, x in enumerate((-1, 0, 1)):
                q = O + V(x * L * .3 + s * L * .05, g["foot"] * .35, 0); e = O + V(x * L * .46 + s * L * .05, g["foot"] * .42, L * (.62 if x else .74))
                p.cap("toe_" + n, q, e, g["foot"] * .72, g["foot"] * .6, dark)
    return p


def _frame(up):
    y = unit(up); x = unit(np.cross(y, V(0, 0, 1))) if abs(y[2]) < .95 else V(1, 0, 0); z = np.cross(x, y); return np.stack([x, y, z], 1)


def toe_claws(b, J, g, long=.09, col=CLAW, r=.016):
    for s, n in ((1, "l"), (-1, "r")):
        O = side(s, J["toe"]); L = g["paw"]
        for x in (-1, 0, 1):
            e = O + V(x * L * .46 + s * L * .05, g["foot"] * .5, L * (.62 if x else .74) + g["foot"] * .35)
            b.spike("toe_" + n, e, e + V(x * .01, -g["foot"] * .45, long), r, col, 5, bend=(0, long * .22, 0))


def paw_hand(p, b, n, s, J, size, col, claw=.1, curl=.5, r=.03, claw_col=CLAW, claw_r=.014):
    """A hand of four fingers and a thumb, half closed, hanging from the wrist."""
    H = side(s, J["hand"]); F = side(s, J["fore"]); d = unit(H - F); fwd = unit(V(0, 0, 1) - d * d[2]) if abs(d[2]) < .9 else V(0, 1, 0); out = np.cross(d, fwd) # d down the arm
    p.ell("hand_" + n, H + d * size * .42, V(size * .42, size * .5, size * .26), col, turn=np.stack([unit(np.cross(d, V(1, 0, 0)))if False else unit(fwd), -d, np.cross(unit(fwd), -d)], 1))
    for i in range(4):
        o = fwd * (i - 1.5) * size * .27; a = H + d * size * .72 + o; w = V(-s, 0, 0) # curls to the palm, which faces the body
        m = a + d * size * .42 + w * size * .12 * curl + o * .15; e = m + d * size * .3 * (1 - curl * .5) + w * size * .42 * curl
        p.cap("hand_" + n, a, m, r, r * .85, col); p.cap("hand_" + n, m, e, r * .85, r * .7, col)
        if claw: b.spike("hand_" + n, e, e + unit(e - m) * claw * .8 + w * claw * .35 + d * claw * .25, claw_r, claw_col, 5, bend=d * claw * .12)
    a = H + d * size * .3 + fwd * size * .38; e = a + fwd * size * .3 + d * size * .32 - V(s, 0, 0) * size * .2
    p.cap("hand_" + n, a, e, r, r * .75, col)
    if claw: b.spike("hand_" + n, e, e + unit(e - a) * claw * .8, claw_r, claw_col, 5)


class Head:
    """A head made in its own space (z to the nose, y up, the head's bone at its origin), then put on."""
    def __init__(s, at, turn=0.0, size=1.0): s.at, s.R, s.k = np.asarray(at, float), rot((1, 0, 0), turn), size
    def __call__(s, x, y, z): return s.at + s.R @ (V(x, y, z) * s.k)
    def d(s, x, y, z): return s.R @ V(x, y, z)


def teeth(b, h, bone, pts, n, long, r, way, col=OLD_BONE, big=(), big_k=2.2, seed=1, sides=4):
    """A row of them along a line of the gum, some longer (`big`: which)."""
    g = np.random.default_rng(seed); pts = [np.asarray(q, float) for q in pts]
    for i, x in enumerate(np.linspace(0, len(pts) - 1, n)):
        k = min(int(x), len(pts) - 2); q = pts[k] + (pts[k + 1] - pts[k]) * (x - k); l = long * g.uniform(.75, 1.2) * (big_k if i in big else 1); w = np.asarray(way, float) + g.normal(0, .12, 3)
        a = h(*q); b.spike(bone, a - h.d(*w) * l * .25 * h.k, a + h.d(*w) * l * h.k, r * h.k * (1.5 if i in big else 1), col * g.uniform(.75, 1.1), sides)


def eyes(b, h, at, r, col=EYE, slit=True, lid=None):
    """Small and deep, alight."""
    r = r * 1.35
    for s in (1, -1):
        c = h(at[0] * s, at[1], at[2]); T = []
        for lat in range(3):
            for lon in range(6):
                def q(i, j): t = np.pi * i / 3; f = 2 * np.pi * j / 6; return c + r * h.k * V(np.sin(t) * np.cos(f), np.cos(t), np.sin(t) * np.sin(f))
                if lat < 2: T.append([q(lat, lon), q(lat + 1, lon + 1), q(lat + 1, lon)])
                if lat > 0: T.append([q(lat, lon), q(lat, lon + 1), q(lat + 1, lon + 1)])
        b.faces("head", T, col, GLOW, 0.05)
        if slit: b.box("head", h(at[0] * s, at[1], at[2] + r * .92), V(r * .28, r * 1.25, r * .3) * h.k, V(.06, .01, 0), turn=h.R, mat=SKIN)


def grille(b, bone, c, turn, w, hgt, bars=4, ring=IRON_C, deep=.05, round_=True, embers=True):
    """A furnace door set in flesh: a ring of iron, bars, and fire behind."""
    c = np.asarray(c, float); T = turn; n = 9
    pts = [c + T @ V(np.cos(a) * w, np.sin(a) * hgt, 0) for a in np.arange(n) * 2 * np.pi / n]
    t = w * .17
    for i in range(n): b.tube(bone, [pts[i], pts[(i + 1) % n]], [t, t], ring, 5, IRON)
    for i in range(n):
        if i % 2 == 0: b.box(bone, pts[i] + T @ V(0, 0, t * .9), V(t, t, t) * .8, IRON_PALE, turn=T)
    for i in range(bars):
        x = (i - (bars - 1) / 2) * 2 * w * .8 / bars; y = hgt * np.sqrt(max(0, 1 - (x / w) ** 2)); b.box(bone, c + T @ V(x, 0, t * .45), (w * .12, y * 2, t * .5), COAL, turn=T)
    if embers:
        ring_ = [c + T @ V(np.cos(a) * w * .92, np.sin(a) * hgt * .92, -deep * .3) for a in np.arange(n) * 2 * np.pi / n]; m = c + T @ V(0, 0, -deep * .1)
        b.faces(bone, [[m, ring_[i], ring_[(i + 1) % n]] for i in range(n)], FIRE, GLOW, .3)


def plate(b, bone, c, turn, size, col=IRON_C, bow=.35, n=5, thick=.02, rivets=True, mat=IRON):
    """A bowed plate, riveted on: across x it bends round, y is its length."""
    c = np.asarray(c, float); T = turn; w, h = size
    def q(u, v, d): a = (u - .5) * 2 * bow * 1.6; R = w / max(.01, 2 * np.sin(min(1.5, bow * 1.6))); return c + T @ V(np.sin(a) * (R + d), (v - .5) * h * (1 - .16 * abs(u - .5) * 2), (np.cos(a) - 1) * (R + d) + d)
    F = []
    for i in range(n):
        a, e = i / n, (i + 1) / n
        F += _quad(q(a, 0, thick), q(e, 0, thick), q(e, 1, thick), q(a, 1, thick)) + _quad(q(e, 0, 0), q(a, 0, 0), q(a, 1, 0), q(e, 1, 0))
        F += _quad(q(a, 1, thick), q(e, 1, thick), q(e, 1, 0), q(a, 1, 0)) + _quad(q(e, 0, thick), q(a, 0, thick), q(a, 0, 0), q(e, 0, 0))
    F += _quad(q(0, 0, 0), q(0, 0, thick), q(0, 1, thick), q(0, 1, 0)) + _quad(q(1, 0, thick), q(1, 0, 0), q(1, 1, 0), q(1, 1, thick))
    b.faces(bone, F, col, mat, .14)
    if rivets:
        for u in (.08, .5, .92):
            for v in (.1, .9): b.box(bone, q(u, v, thick * 1.3), V(1, 1, 1) * min(w, h) * .075, IRON_PALE, turn=T)


def _quad(a, b, c, d): return [[a, b, c], [a, c, d]]


def strap(b, bone, pts, w, col=LEATHER, n=None):
    b.tube(bone, pts, [w] * len(pts), col, 4, SKIN, .14, flat=((0, 0, 1), .35))


def ring_on(p, y, z_way=V(0, 1, 0), n=12, out=.012, bone_filter=None, tilt=0.0, at=(0, 0)):
    """The outline of a body at height y: for belts and straps that lie on it."""
    pts = []; trunk = [q for q in p.prims if not str(q.bone).startswith(("arm", "fore", "hand", "clav"))]
    class T:
        field = staticmethod(lambda x: np.min([q.d(x) for q in trunk], 0) - T.k * .3)
    T.k = p.k; body = p; p = T
    for a in np.arange(n) * 2 * np.pi / n:
        d = V(np.sin(a), 0, np.cos(a)); lo, hi = 0.0, 1.6
        for _ in range(22):
            m = (lo + hi) / 2; q = V(at[0], y, at[1]) + d * m; q[1] += tilt * (d @ V(1, 0, 0)) * m
            if p.field(q[None])[0] < 0: lo = m
            else: hi = m
        q = V(at[0], y, at[1]) + d * (lo + out); q[1] += tilt * d[0] * lo; pts.append(q)
    return pts


def belt(b, p, bone, y, w=.035, col=LEATHER, tilt=0.0, at=(0, 0), n=12, out=.0, buckle=None, mat=SKIN):
    pts = ring_on(p, y, n=n, out=out, tilt=tilt, at=at); F = []
    c = V(at[0], y, at[1]); up = V(0, 1, 0)
    for i in range(n):
        a, e = pts[i], pts[(i + 1) % n]; oa, oe = unit((a - c) * V(1, 0, 1)) * .02, unit((e - c) * V(1, 0, 1)) * .02
        F += _quad(a - up * w + oa, e - up * w + oe, e + up * w + oe, a + up * w + oa) + _quad(a + up * w + oa, e + up * w + oe, e + up * w - oe, a + up * w - oa) + _quad(a - up * w - oa, e - up * w - oe, e - up * w + oe, a - up * w + oa)
    b.faces(bone, F, col, mat, .14)
    if buckle is not None: b.box(bone, pts[0] + V(0, 0, .03), (w * 2.6, w * 2.4, .03), buckle)
    return pts


def chain(b, bone, a, e, sag, n=8, r=.02, col=IRON_PALE):
    a, e = np.asarray(a, float), np.asarray(e, float)
    for i in range(n):
        t = (i + .5) / n; q = a + (e - a) * t - V(0, sag * 4 * t * (1 - t), 0); d = unit((e - a) - V(0, sag * 4 * (1 - 2 * t), 0)); sd = unit(np.cross(d, V(0, 1, 0) if i % 2 else V(.3, 0, 1)))
        L = np.linalg.norm(e - a) / n * .75
        b.box(bone, q, (r * (1.7 if i % 2 else .7), L, r * (.7 if i % 2 else 1.7)), col, turn=np.stack([sd, d, np.cross(sd, d)], 1))


def scars(seed, n, lo, hi, col=V(.34, .13, .1), w=.012, long=.16):
    """Old cuts, hairless."""
    g = np.random.default_rng(seed); cuts = [(g.uniform(lo, hi), unit(g.normal(0, 1, 3)) * long * g.uniform(.5, 1.2)) for _ in range(n)]
    def fn(v, nrm, c, part):
        for a, d in cuts:
            t = np.clip((v - a) @ d / (d @ d), 0, 1); r = np.linalg.norm(v - a - t[:, None] * d, axis=1) + (noise(v, 40) - .5) * .02
            c = c + (col - c) * (smooth(w * 1.9, w * .5, r) * .8)[:, None]
        return c
    return fn


def patches(f, at, col, sharp=.08, part=None, k=.85):
    """Coat markings where a noise is high."""
    def fn(v, n, c, name):
        if part and name not in part: return c
        return c + (np.asarray(col) - c) * (smooth(at, at + sharp, noise(v, f)) * k)[:, None]
    return fn


def grime(top=.55, col=V(.05, .042, .038), k=.75):
    """Soot and mud from the feet up."""
    def fn(v, n, c, name): return c + (col - c) * (smooth(top, 0, v[:, 1] + (noise(v, 7) - .5) * .3) * k)[:, None]
    return fn


def onto(p, q, out=0.0):
    """The nearest place on a body's skin, `out` over it."""
    q = np.asarray(q, float).copy()
    for _ in range(12):
        d = p.field(q[None])[0]; n = p.grad(q[None])[0]; q = q - n * np.clip(d, -.08, .08)
    return q + p.grad(q[None])[0] * out


def lay(b, p, bone, pts, w, col=LEATHER, out=.006, steps=4, mat=SKIN, thick=.012, studs=None):
    """A strap or a pipe's bed laid over a body through these points, lying on it all the way. bone: one, or one for each stretch."""
    pts = [np.asarray(q, float) for q in pts]; line = []
    for i in range(len(pts) - 1): line += [(pts[i] + (pts[i + 1] - pts[i]) * t / steps, i) for t in range(steps)]
    line.append((pts[-1], len(pts) - 2)); P = [onto(p, q, out) for q, _ in line]; N = [p.grad(q[None])[0] for q in P]; up = []
    for i in range(len(P)):
        t = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]); up.append(unit(np.cross(N[i], t)))
    for i in range(len(P) - 1):
        a, e, ua, ue, na, ne = P[i], P[i + 1], up[i] * w, up[i + 1] * w, N[i] * thick, N[i + 1] * thick; bn = bone if isinstance(bone, str) else bone[line[i][1]]
        b.faces(bn, _quad(a - ua + na, e - ue + ne, e + ue + ne, a + ua + na) + _quad(a + ua + na, e + ue + ne, e + ue - ne, a + ua - na) + _quad(a - ua - na, e - ue - ne, e - ue + ne, a - ua + na), col, mat, .14)
        if studs is not None and i % studs == 0: b.box(bn, a + na * 1.3, V(1, 1, 1) * w * .5, IRON_PALE)


def facing(p, q):
    """A turn whose z leaves the skin at q, y as upright as it can."""
    n = p.grad(np.asarray(q, float)[None])[0]; x = unit(np.cross(V(0, 1, 0), n)); return np.stack([x, np.cross(n, x), n], 1)


def hooves(b, J, g, size=.13, col=CLAW, cloven=True, shod=True):
    for s, n in ((1, "l"), (-1, "r")):
        O = side(s, J["toe"])
        for x in ((-.5, .5) if cloven else (0,)):
            c = O + V(x * size * .95, -.02, size * .28); w = size * (.44 if cloven else .8)
            b.tube("toe_" + n, [c + V(0, size * .5, -size * .16), c + V(0, size * .2, size * .0), V(c[0], .005, c[2] + size * .2)], [w * .7, w * .86, w * 1.06], col, 7, SKIN, .14)
            if shod: b.tube("toe_" + n, [V(c[0], .035, c[2] + size * .13), V(c[0], .0, c[2] + size * .17)], [w * 1.16, w * 1.18], IRON_PALE, 7, IRON)


def horn(b, bone, pts, r, col=OLD_BONE, tip=None, sides=7):
    """A horn or a tusk along a curve, ringed, its tip shod with iron."""
    n = 7; P = [np.asarray(q, float) for q in pts]; C = []
    for i in range(n + 1):
        t = i / n; Q = P
        while len(Q) > 1: Q = [Q[k] * (1 - t) + Q[k + 1] * t for k in range(len(Q) - 1)]
        C.append(Q[0])
    R = [r * (1 - (i / n) ** 1.4) + .002 for i in range(n + 1)]
    for i in range(n): b.tube(bone, C[i:i + 2], [R[i] * (1.06 if i % 2 else 1.0), R[i + 1]], (col * (1 - .1 * (i % 2))) if tip is None or i < n - 3 else tip, sides, SKIN if tip is None or i < n - 3 else IRON, .12)
    return C, R
