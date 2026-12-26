from anatomy import *


def make():
    b = Beast("quartermistress"); fur, dark, hide = V(.31, .2, .135), V(.105, .074, .06), V(.46, .28, .22)
    J = dict(hips=(0, 1.62, -.26), spine=(0, 1.98, -.28), chest=(0, 2.56, -.12), neck=(0, 3.06, .26), head=(0, 3.12, .7), jaw=(0, 2.98, .8),
             clav=(.34, 2.94, .1), arm=(.84, 2.88, .1), fore=(1.08, 2.08, -.06), hand=(1.06, 1.36, .26),
             thigh=(.4, 1.56, -.24), shin=(.52, .94, .14), foot=(.52, .4, -.26), toe=(.54, .1, .0), ear=(.24, 3.42, .62), tail=[(0, 1.66, -.72), (0, 1.56, -.86)])
    skeleton(b, J); b.bone("bucket", "chest", (0, 2.5, -.95))
    g = dict(delt=.44, arm=.28, elbow=.21, fore=.25, wrist=.17, thigh=.37, knee=.22, calf=.19, hock=.14, foot=.135, paw=.42)
    p = b.part("body", .05, 3600, .08)
    p.ell("chest", (0, 2.58, -.04), (.78, .66, .66), fur, turn=euler(18)); p.ell("chest", (0, 3.06, -.26), (.62, .44, .54), dark, turn=euler(24)); p.ell("spine", (0, 2.02, -.02), (.72, .52, .68), hide, turn=euler(6)); p.ell("hips", (0, 1.64, -.24), (.6, .4, .5), fur)
    p.cap(("chest", "neck"), (0, 2.94, .04), (0, 3.12, .5), .46, .38, fur)
    for s, n in ((1, "l"), (-1, "r")): p.cap("clav_" + n, (s * .2, 2.94, .12), (s * .72, 2.92, .1), .36, .38, fur); p.cap("chest", (s * .2, 2.56, .5), (s * .5, 2.66, .36), .27, .23, fur * .8)
    limbs(p, J, g, fur, hide, dark, arms=("l",)); p.ell("arm_r", (-.92, 2.94, .1), (.36, .42, .38), fur, pull=.8); p.cap("arm_r", (-.84, 2.88, .1), (-1.02, 2.34, .0), .28, .24, hide)
    hands = b.part("hands", .03, 620, .03); paw_hand(hands, b, "l", 1, J, .46, dark, claw=.34, curl=.45, r=.075, claw_r=.045, claw_col=OLD_BONE)
    h = Head((0, 3.12, .7), 12, 2.5); q = b.part("head", .027, 1900, .038)
    q.ell("head", h(0, .04, .01), V(.135, .118, .14) * h.k, fur); q.cap("head", h(0, .01, .1), h(0, -.022, .27), .078 * h.k, .054 * h.k, fur * .5 + hide * .5); q.ell("head", h(0, .006, .305), V(.04, .03, .028) * h.k, V(.02, .016, .016), mat=SKIN)
    for s in (1, -1):
        q.ell("head", h(s * .092, -.025, .04), V(.055, .085, .09) * h.k, fur); q.cap("head", h(s * .026, .082, .14), h(s * .1, .098, .07), .026 * h.k, .03 * h.k, dark); q.cut(h(s * .058, .044, .14), h(s * .085, .056, .11), .02 * h.k, .021 * h.k, col=(.02, .012, .01))
        for i in range(3): q.cap("head", h(s * .012, .044 - i * .008, .18 + i * .035), h(s * .05, .008 - i * .008, .165 + i * .035), .013 * h.k, .009 * h.k, dark)
        q.cap("head", h(s * .05, -.03, .16), h(s * .042, -.045, .27), .03 * h.k, .026 * h.k, dark)
    q.cut(h(0, -.075, .05), h(0, -.078, .33), .022 * h.k, .027 * h.k, col=GUM, squash=(2.6, 1, 1), turn=h.R)
    e = b.part("ears", .024, 190, .02)
    for s, n in ((1, "l"), (-1, "r")): t = euler(-6, s * 24, -s * 30); c = h(s * .115, .13, -.03); e.ell("ear_" + n, c, V(.046, .052, .02) * h.k, dark, turn=t); e.cut(c + t @ V(0, 0, .065), c + t @ V(0, .03, .066), .06, .045, col=(.16, .07, .06))
    e.cut(h(.17, .17, -.03), h(.13, .18, -.03), .05, .03)
    j = b.part("jaw", .027, 520, .032)
    for s in (1, -1): j.cap("jaw", h(s * .082, -.088, .04), h(s * .034, -.125, .235), .038 * h.k, .03 * h.k, dark)
    j.cap("jaw", h(0, -.12, .09), h(0, -.13, .245), .048 * h.k, .038 * h.k, dark); j.cut(h(0, -.075, .05), h(0, -.088, .29), .026 * h.k, .024 * h.k, col=GUM, squash=(2, 1, 1), turn=h.R)
    b.tube("jaw", [h(0, -.1, .08), h(0, -.084, .17), h(.01, -.09, .25)], [.075, .085, .03], TONGUE, 7, SKIN, .1, flat=((0, 1, 0), .4), smooth_=True)
    for s in (1, -1): teeth(b, h, "head", [(s * .06, -.05, .12), (s * .05, -.058, .21), (s * .022, -.058, .295)], 9, .03, .009, (0, -1, .05), seed=3 + s, big=(7,), big_k=2.6); teeth(b, h, "jaw", [(s * .058, -.095, .12), (s * .04, -.1, .2), (s * .018, -.102, .262)], 8, .028, .0085, (0, 1, .05), seed=8 + s, big=(7,), big_k=2.3)
    eyes(b, h, (.066, .046, .134), .0115)
    # half her face is iron: a plate over the cheek, a lens for an eye, a jaw strut
    P = [h(-.02, .13, .1), h(-.06, .15, .0), h(-.13, .1, -.02), h(-.155, .0, .02), h(-.14, -.07, .06), h(-.09, -.05, .16), h(-.062, -.01, .24), h(-.03, .05, .2)]; o = h.d(-.045, .015, .02); Q = [q_ + o for q_ in P]; m_ = sum(Q) / 8 + h.d(-.05, .01, .03); T = []
    for i in range(8): a, e_ = Q[i], Q[(i + 1) % 8]; T += [[m_, a, e_], [a, P[i], P[(i + 1) % 8]], [a, P[(i + 1) % 8], e_]]
    T = np.array(T, float); n_ = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); f_ = ((T.mean(1) - h(0, 0, .08)) * n_).sum(1) < 0; T[f_] = T[f_][:, ::-1]; b.faces("head", T, IRON_C, IRON, .15)
    [b.box("head", q_ * .85 + m_ * .15 + h.d(-.02, .0, .01), (.045,) * 3, IRON_PALE) for q_ in Q[::1]]
    d = h.d(-.5, .1, 1); d /= np.linalg.norm(d); c = h(-.085, .05, .14); b.tube("head", [c - d * .04, c + d * .1, c + d * .15], [.085, .085, .07], BRASS, 10); L = [c + d * .152 + h.R @ V(np.cos(a), np.sin(a), .5 * np.cos(a)) * .06 for a in np.arange(9) * 2 * np.pi / 9]; b.faces("head", [[c + d * .17, L[i], L[(i + 1) % 9]] for i in range(9)], V(1, .16, .05), GLOW, .15)
    b.tube("head", [h(-.15, .02, .0), h(-.2, -.02, -.06), h(-.12, -.06, -.12)], [.05, .05, .05], COAL * 1.6, 7)
    # the apron, chains, shells
    lay(b, p, "chest", [(0, 2.8, .7), (0, 2.4, .8), (0, 2.06, .7)], .4, LEATHER * 1.2, .03, 4, thick=.02); lay(b, p, ("spine", "hips"), [(0, 2.08, .7), (0, 1.8, .7), (0, 1.3, .5)], .46, LEATHER, .05, 4, thick=.02)
    c = onto(p, (0, 2.2, .9), .13); grille(b, "spine", c, facing(p, c), .3, .26, 6)
    for s in (1, -1): lay(b, p, "chest", [(s * .42, 3.24, -.12), (s * .48, 3.04, .34), (s * .4, 2.6, .6), (s * .42, 2.2, .56)], .075, LEATHER * .8, .025, 5, thick=.02, studs=2)
    for i in range(9): t = i / 8; c = onto(p, V(.44, 3.02, .4) * (1 - t) + V(-.4, 2.36, .7) * t, .075); b.tube("chest", [c + V(-.03, -.07, 0), c + V(.03, .07, 0), c + V(.05, .13, .0)], [.042, .042, .006], BRASS, 7)
    belt(b, p, "hips", 1.72, .1, buckle=IRON_PALE, at=(0, -.2)); [chain(b, "hips", (s * .3, 1.7, .4), (s * .64, 1.7, -.1), .16, 9, .034) for s in (1, -1)]
    for i in range(3): c = V(.34 + .16 * (i - 1), 1.5 - .06 * (i % 2), .36 - .1 * i); b.tube("hips", [c + V(0, .1, 0), c + V(0, .0, .02), c + V(0, -.11, .08)], [.08, .09, .035], BONE, 7, SKIN)
    c = V(0, 2.5, -.95) # what she feeds the arm from
    b.box("bucket", c, (.86, .84, .34), RUST * .7); b.box("bucket", c + V(0, .44, 0), (.92, .08, .4), IRON_C); b.box("bucket", c + V(0, -.3, 0), (.92, .08, .4), IRON_C)
    for i in range(4): x = (i - 1.5) * .21; b.tube("bucket", [c + V(x, .4, -.02), c + V(x, .62, -.02), c + V(x, .8, -.02)], [.085, .085, .012], BRASS, 8); b.tube("bucket", [c + V(x, -.2, -.17), c + V(x, .3, -.17)], [.04, .04], IRON_PALE, 6)
    for s in (1, -1): b.tube("chest", [(s * .5, 2.9, -.62), (s * .56, 3.4, -.8), (s * .56, 3.74, -.84)], [.1, .092, .1], IRON_C, 9); b.tube("chest", [(s * .56, 3.68, -.835), (s * .56, 3.82, -.85)], [.135, .14], RUST, 9)
    # the arm that is a cannon: from the elbow down there is no more bear
    F, H = side(-1, J["fore"]), side(-1, J["hand"]); d = unit(H - F); a = F - d * .1
    b.tube("arm_r", [V(-.98, 2.4, .02), F + V(0, .06, 0)], [.27, .25], IRON_C, 10); b.tube("arm_r", [V(-.96, 2.44, .03), V(-.98, 2.36, .02)], [.31, .31], BRASS, 10)
    b.tube("fore_r", [F - d * .16, F + d * .1, F + d * .55, F + d * 1.35], [.26, .31, .27, .2], IRON_C, 12); b.tube("fore_r", [F + d * 1.28, F + d * 1.5, F + d * 1.56], [.26, .29, .25], RUST, 12); L = [F + d * 1.555 + .19 * (np.cos(t) * V(1, 0, 0) + np.sin(t) * unit(np.cross(d, V(1, 0, 0)))) for t in np.arange(10) * 2 * np.pi / 10]; b.faces("fore_r", [[F + d * 1.555, L[(i + 1) % 10], L[i]] for i in range(10)], V(.8, .2, .05), GLOW, .2)
    for t in (.0, .32, .62, .94): b.tube("fore_r", [F + d * t, F + d * (t + .07)], [.345 - t * .1] * 2, (BRASS, IRON_PALE)[int(t * 10) % 2] * .8, 12)
    o1, o2 = V(1, 0, 0) - d * d[0], np.cross(d, V(1, 0, 0))
    for an in (.6, 2.2, 3.8, 5.4): o = unit(o1) * np.cos(an) + unit(o2) * np.sin(an); b.tube("fore_r", [F + d * .02 + o * .34, F + d * .9 + o * .29], [.035, .035], IRON_PALE, 6); b.spike("fore_r", F + d * 1.44 + o * .24, F + d * 1.72 + o * .4, .06, IRON_PALE, 5, mat=IRON)
    b.tube("chest", [(-.42, 2.78, -.92), (-.8, 2.9, -.66)], [.09, .09], COAL * 1.6, 8); b.tube("arm_r", [(-.8, 2.9, -.66), (-1.14, 2.6, -.42), (-1.1, 2.26, -.28)], [.09] * 3, COAL * 1.6, 8)
    plate(b, "arm_l", onto(p, (1.12, 3.2, .1), .04), rot((0, 1, 0), 90) @ euler(-36), (.74, .6), IRON_C, .5, 7, .04); c = onto(p, (1.12, 3.2, .1), .04); [b.spike("arm_l", c + V(.04, .08, z), c + V(.26, .5, z * 1.4), .075, IRON_PALE, 5, mat=IRON) for z in (-.2, 0, .2)]
    b.tufts("neck", [h(0, .13, -.04), (0, 3.58, .16)], (0, .6, -.8), .32, dark, .09, 9, .3, 3, "chest"); b.tufts("chest", [(-.4, 3.38, -.1), (0, 3.52, -.16), (.4, 3.38, -.1)], (0, .5, -.8), .34, dark, .09, 14, .35, 4); b.tufts("chest", [(0, 3.46, -.3), (0, 3.2, -.72)], (0, .4, -.9), .3, dark, .09, 7, .35, 5)
    for s, n in ((1, "l"), (-1, "r")): b.tufts("head", [h(s * .13, -.03, .0), h(s * .09, -.1, .08)], (s * .6, -.6, -.5), .22, fur * .6, .055, 6, .2, 9 + s); b.tufts("thigh_" + n, [side(s, (.76, 1.5, -.24)), side(s, (.74, 1.1, -.0))], (s * .5, -.8, -.4), .2, dark, .06, 7, .25, 12)
    b.tufts("fore_l", [(1.26, 2.1, -.16), (1.26, 1.7, .02)], (.4, -.7, -.6), .24, dark, .065, 7, .25, 8); toe_claws(b, J, g, .24, r=.045, col=OLD_BONE)
    b.paint(patches(4, .54, dark * 1.2, .12, ("body",), .7)); b.paint(scars(31, 16, V(-.8, 1, -.4), V(.8, 3.3, .9), w=.022, long=.36)); b.paint(grime(.9))
    b.meta.update(tall=3.7, marks={"mouth": ["jaw", list(h(0, -.08, .28))], "muzzle": ["fore_r", list(F + d * 1.6)], "furnace": ["spine", [0, 2.2, .75]], "smoke": ["chest", [.56, 3.86, -.85]], "smoke2": ["chest", [-.56, 3.86, -.85]]}); return b
